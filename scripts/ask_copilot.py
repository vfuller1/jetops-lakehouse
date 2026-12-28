"""
JetOps Fleet Maintenance Copilot - interactive console
Usage: python scripts/ask_copilot.py
"""
from azure.ai.projects import AIProjectClient
from azure.identity import AzureCliCredential

from demo_questions import AGENT_NAME, ENDPOINT, ask

project = AIProjectClient(endpoint=ENDPOINT, credential=AzureCliCredential())
openai_client = project.get_openai_client()
print(f"\nConnected to: {AGENT_NAME}")
print("Type your question and press Enter. Type 'exit' to quit.\n")

while True:
    question = input("You: ").strip()
    if question.lower() in ("exit", "quit", "q"):
        break
    if not question:
        continue
    print(f"\nCopilot: {ask(openai_client, question)}\n")