#!/usr/bin/env python3
"""
AWS Organizations Account Inventory
Generates a comprehensive inventory of all accounts across the organization.
"""

import boto3
import csv
import json
import sys
from datetime import datetime
from typing import Any


def get_org_client() -> boto3.client:
    return boto3.client("organizations")


def get_all_accounts(client) -> list[dict]:
    accounts = []
    paginator = client.get_paginator("list_accounts")
    for page in paginator.paginate():
        accounts.extend(page["Accounts"])
    return accounts


def get_account_ou(client, account_id: str) -> str:
    try:
        response = client.list_parents(ChildId=account_id)
        parent = response["Parents"][0]
        if parent["Type"] == "ROOT":
            return "Root"
        ou_response = client.describe_organizational_unit(
            OrganizationalUnitId=parent["Id"]
        )
        return ou_response["OrganizationalUnit"]["Name"]
    except Exception:
        return "Unknown"


def get_account_tags(client, account_id: str) -> dict:
    try:
        response = client.list_tags_for_resource(ResourceId=account_id)
        return {tag["Key"]: tag["Value"] for tag in response["Tags"]}
    except Exception:
        return {}


def get_scps_for_account(client, account_id: str) -> list[str]:
    try:
        response = client.list_policies_for_target(
            TargetId=account_id, Filter="SERVICE_CONTROL_POLICY"
        )
        return [p["Name"] for p in response["Policies"]]
    except Exception:
        return []


def build_inventory(client) -> list[dict[str, Any]]:
    print("Fetching all accounts from AWS Organizations...")
    accounts = get_all_accounts(client)
    inventory = []

    for account in accounts:
        account_id = account["Id"]
        print(f"  Processing account {account_id} ({account['Name']})...")

        ou_name = get_account_ou(client, account_id)
        tags = get_account_tags(client, account_id)
        scps = get_scps_for_account(client, account_id)

        inventory.append({
            "AccountId": account_id,
            "AccountName": account["Name"],
            "Email": account["Email"],
            "Status": account["Status"],
            "OrganizationalUnit": ou_name,
            "JoinedTimestamp": account["JoinedTimestamp"].isoformat(),
            "Environment": tags.get("Environment", ""),
            "Owner": tags.get("Owner", ""),
            "CostCenter": tags.get("CostCenter", ""),
            "SCPs": ", ".join(scps),
        })

    return inventory


def export_csv(inventory: list[dict], output_file: str) -> None:
    if not inventory:
        return
    with open(output_file, "w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=inventory[0].keys())
        writer.writeheader()
        writer.writerows(inventory)
    print(f"CSV exported to {output_file}")


def export_json(inventory: list[dict], output_file: str) -> None:
    with open(output_file, "w") as f:
        json.dump(inventory, f, indent=2)
    print(f"JSON exported to {output_file}")


def print_summary(inventory: list[dict]) -> None:
    total = len(inventory)
    active = sum(1 for a in inventory if a["Status"] == "ACTIVE")
    by_ou: dict[str, int] = {}
    for account in inventory:
        ou = account["OrganizationalUnit"]
        by_ou[ou] = by_ou.get(ou, 0) + 1

    print(f"\n{'='*50}")
    print(f"ORGANIZATION INVENTORY SUMMARY")
    print(f"{'='*50}")
    print(f"Total Accounts:  {total}")
    print(f"Active Accounts: {active}")
    print(f"\nAccounts by OU:")
    for ou, count in sorted(by_ou.items()):
        print(f"  {ou:<30} {count}")
    print(f"{'='*50}\n")


def main():
    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    client = get_org_client()

    try:
        inventory = build_inventory(client)
        print_summary(inventory)
        export_csv(inventory, f"account_inventory_{timestamp}.csv")
        export_json(inventory, f"account_inventory_{timestamp}.json")
        print("Inventory complete.")
    except Exception as e:
        print(f"Error: {e}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
