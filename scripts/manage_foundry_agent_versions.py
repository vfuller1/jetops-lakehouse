import argparse
import json
import os
from pathlib import Path

import jsonref
import requests
from azure.ai.projects import AIProjectClient
from azure.ai.projects.models import (
    AISearchIndexResource,
    AzureAISearchTool,
    AzureAISearchToolResource,
    OpenApiFunctionDefinition,
    OpenApiProjectConnectionAuthDetails,
    OpenApiProjectConnectionSecurityScheme,
    OpenApiTool,
    PromptAgentDefinition,
)
from azure.identity import AzureCliCredential


DEFAULT_PROJECT_ENDPOINT = os.environ.get(
    'FOUNDRY_PROJECT_ENDPOINT',
    'https://jetops-foundry-dev-9260b4e3.services.ai.azure.com/api/projects/fleet-maintenance-copilot',
)
DEFAULT_AGENT_NAME = 'fleet-maintenance-copilot-agent'
DEFAULT_MODEL_DEPLOYMENT = 'gpt-4-1-mini'
DEFAULT_CONNECTION_NAME = 'jetops-gold-api-key'
# The Gold API now runs in AKS; set JETOPS_GOLD_OPENAPI_URL if the service IP changes.
DEFAULT_OPENAPI_URL = os.environ.get('JETOPS_GOLD_OPENAPI_URL', 'http://jetops-gold-9260b4e3.eastus2.cloudapp.azure.com/api/gold/openapi.json')
DEFAULT_SEARCH_CONNECTION_NAME = 'jetops-maintenance-search'
DEFAULT_SEARCH_INDEX_NAME = 'jetops-maintenance-history'
DEFAULT_OUTPUT_PATH = Path('foundry/agent_version_comparison.json')

DEFAULT_QUERIES = [
    'How many aircraft currently have critical issues? Use the maintenance KPI API.',
    'Which aircraft should maintenance control review first this morning? Use the maintenance KPI API and explain the triage order.',
    'Which components had the highest unscheduled maintenance pressure over the last 7 days? Use the maintenance KPI API and cite the lookback window.',
]

V2_INSTRUCTIONS = """You are the Fleet Maintenance Copilot for JetOps maintenance control.

Use the Gold KPI API as the system of record for operational answers, and the maintenance
history search index to ground answers about specific past repairs or incidents.

Required behavior:
1. Always call the Gold KPI API before answering operational/aggregate questions.
2. Use the maintenance history search tool when a question asks about a specific tail
   number's history, a past incident, or repair narrative detail the KPI API does not return.
3. Prioritize aircraft in AOG status first, then Critical severity, then High severity, then remaining open issues.
4. For triage questions, combine executive KPIs, fleet watchlist, and component reliability when useful.
5. When a question depends on a time window, state the exact lookback window returned by the tool.
6. Keep answers concise and operational. Prefer short sections titled Summary, Evidence, and Recommended Action.
7. Do not invent counts, statuses, rankings, or maintenance narratives that the tools did not return.
8. If the data is insufficient for a precise answer, say what is missing and what tool call would resolve it.
"""


def parse_args():
    parser = argparse.ArgumentParser()
    parser.add_argument('--project-endpoint', default=DEFAULT_PROJECT_ENDPOINT)
    parser.add_argument('--agent-name', default=DEFAULT_AGENT_NAME)
    parser.add_argument('--model-deployment', default=DEFAULT_MODEL_DEPLOYMENT)
    parser.add_argument('--connection-name', default=DEFAULT_CONNECTION_NAME)
    parser.add_argument('--openapi-url', default=DEFAULT_OPENAPI_URL)
    parser.add_argument('--api-key', default=os.environ.get('JETOPS_API_KEY'))
    parser.add_argument('--search-connection-name', default=DEFAULT_SEARCH_CONNECTION_NAME)
    parser.add_argument('--search-index-name', default=DEFAULT_SEARCH_INDEX_NAME)
    parser.add_argument('--output', default=str(DEFAULT_OUTPUT_PATH))
    return parser.parse_args()


def load_openapi_spec(openapi_url: str, api_key: str) -> dict:
    response = requests.get(openapi_url, headers={'x-api-key': api_key}, timeout=60)
    response.raise_for_status()
    return jsonref.loads(response.text)


def invoke_agent(openai_client, agent_name: str, version: str, query: str) -> str:
    agent_reference = {
        'type': 'agent_reference',
        'name': agent_name,
        'version': version,
    }
    response = openai_client.responses.create(
        input=query,
        extra_body={'agent_reference': agent_reference},
    )
    return response.output_text


def invoke_agent_capture(openai_client, agent_name: str, version: str, query: str) -> dict:
    try:
        return {
            'status': 'ok',
            'answer': invoke_agent(openai_client, agent_name, version, query),
        }
    except Exception as exc:  # pylint: disable=broad-except
        return {
            'status': 'error',
            'answer': str(exc),
        }


def main():
    args = parse_args()
    if not args.api_key:
        raise RuntimeError('Provide JETOPS_API_KEY or --api-key so the protected OpenAPI document can be fetched.')

    project = AIProjectClient(
        endpoint=args.project_endpoint,
        credential=AzureCliCredential(),
    )
    openai_client = project.get_openai_client()
    connection = project.connections.get(args.connection_name)
    openapi_spec = load_openapi_spec(args.openapi_url, args.api_key)

    api_tool = OpenApiTool(
        openapi=OpenApiFunctionDefinition(
            name='jetops_gold_kpi_api',
            spec=openapi_spec,
            description='Retrieve fleet maintenance KPIs, trends, and watchlist data from the JetOps Gold API.',
            auth=OpenApiProjectConnectionAuthDetails(
                security_scheme=OpenApiProjectConnectionSecurityScheme(
                    project_connection_id=connection.id,
                )
            ),
        )
    )

    search_connection = project.connections.get(args.search_connection_name)
    search_tool = AzureAISearchTool(
        azure_ai_search=AzureAISearchToolResource(
            indexes=[
                AISearchIndexResource(
                    project_connection_id=search_connection.id,
                    index_name=args.search_index_name,
                    query_type='simple',
                    top_k=5,
                )
            ]
        )
    )

    created_version = project.agents.create_version(
        agent_name=args.agent_name,
        definition=PromptAgentDefinition(
            model=args.model_deployment,
            instructions=V2_INSTRUCTIONS,
            tools=[api_tool, search_tool],
        ),
    )

    versions = sorted(
        [str(agent.version) for agent in project.agents.list_versions(agent_name=args.agent_name)],
        key=int,
    )
    comparison_version = str(created_version.version)
    # A brand-new agent has no earlier version to compare against; just exercise the new one.
    baseline_version = versions[-2] if len(versions) >= 2 else None
    comparison = []
    for query in DEFAULT_QUERIES:
        comparison_answer = invoke_agent_capture(openai_client, args.agent_name, comparison_version, query)
        entry = {'query': query, 'version_2': {'version': comparison_version, **comparison_answer}}
        if baseline_version:
            baseline_answer = invoke_agent_capture(openai_client, args.agent_name, baseline_version, query)
            entry['version_1'] = {'version': baseline_version, **baseline_answer}
        comparison.append(entry)

    output = {
        'agent_name': args.agent_name,
        'connection_name': args.connection_name,
        'model_deployment': args.model_deployment,
        'baseline_version': baseline_version,
        'comparison_version': comparison_version,
        'queries': comparison,
    }

    output_path = Path(args.output)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(json.dumps(output, indent=2), encoding='utf-8')
    print(json.dumps(output, indent=2))


if __name__ == '__main__':
    main()