"""
JetOps Demo - 3 scripted questions for the Fleet Maintenance Copilot.
Usage: python scripts/demo_questions.py
       python scripts/demo_questions.py 1   # run only question 1
       python scripts/demo_questions.py 2
       python scripts/demo_questions.py 3
"""
import os
import sys

from azure.ai.projects import AIProjectClient
from azure.identity import AzureCliCredential

ENDPOINT   = os.environ.get("FOUNDRY_PROJECT_ENDPOINT", "https://jetops-foundry-dev-9260b4e3.services.ai.azure.com/api/projects/fleet-maintenance-copilot")
AGENT_NAME = os.environ.get("FOUNDRY_AGENT_NAME", "fleet-maintenance-copilot-agent")

QUESTIONS = {
    1: "Which aircraft are currently AOG and what are the open issues?",
    2: "Summarize the current fleet status by severity level.",
    3: "What are the top 3 components with the highest failure rate and what maintenance actions are recommended?",
}


def final_answer(response) -> str:
    # The agent can emit an interim message before its tool calls; show only the last one.
    messages = [item for item in response.output if getattr(item, "type", None) == "message"]
    if messages:
        text = "".join(part.text for part in messages[-1].content if getattr(part, "type", None) == "output_text")
        if text:
            return text
    return response.output_text or "(no response)"


def ask(openai_client, question: str) -> str:
    response = openai_client.responses.create(
        input=question,
        extra_body={"agent_reference": {"type": "agent_reference", "name": AGENT_NAME}},
    )
    return final_answer(response)


def run_question(openai_client, num: int):
    q = QUESTIONS[num]
    print(f"\n{'='*60}")
    print(f"  QUESTION {num}")
    print(f"{'='*60}")
    print(f"  You: {q}")
    print(f"{'='*60}")
    print("\n  Copilot (thinking...)\n")
    print(f"  {ask(openai_client, q)}\n")


if __name__ == "__main__":
    project = AIProjectClient(endpoint=ENDPOINT, credential=AzureCliCredential())
    openai_client = project.get_openai_client()
    print(f"\nConnected to: {AGENT_NAME}\n")

    if len(sys.argv) > 1:
        nums = [int(x) for x in sys.argv[1:] if x.isdigit() and int(x) in QUESTIONS]
    else:
        nums = list(QUESTIONS.keys())

    for n in nums:
        run_question(openai_client, n)
        if n != nums[-1]:
            input("  [Press Enter for next question]")