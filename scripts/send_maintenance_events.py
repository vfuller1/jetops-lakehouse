"""Send JetOps maintenance events straight to Event Hubs.

Uses the same generator as the Function App, so it works without App Service.
Event Hubs Capture then lands the events in the raw container as Avro.
"""

import argparse
import json
import os
import sys
from pathlib import Path

from azure.eventhub import EventData, EventHubProducerClient

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "azure_function_eventhub"))

from maintenance_events import build_maintenance_events


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--count", type=int, default=500)
    parser.add_argument("--seed", type=int)
    parser.add_argument("--eventhub-name", default=os.environ.get("EVENTHUB_NAME", "jetops-maintenance-events-dev"))
    args = parser.parse_args()

    connection_string = os.environ.get("EVENTHUB_CONNECTION_STRING")
    if not connection_string:
        print("Set EVENTHUB_CONNECTION_STRING first.", file=sys.stderr)
        return 1

    events = build_maintenance_events(count=args.count, seed=args.seed)
    producer = EventHubProducerClient.from_connection_string(
        conn_str=connection_string,
        eventhub_name=args.eventhub_name,
    )

    sent = 0
    with producer:
        batch = producer.create_batch()
        for payload in events:
            event = EventData(json.dumps(payload))
            try:
                batch.add(event)
            except ValueError:
                producer.send_batch(batch)
                sent += len(batch)
                batch = producer.create_batch()
                batch.add(event)
        if len(batch):
            producer.send_batch(batch)
            sent += len(batch)

    print(f"Sent {sent} events to {args.eventhub_name}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
