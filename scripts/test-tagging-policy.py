#!/usr/bin/env python3
"""Credential-free Terraform template rendering and OPA 1.7.1 regression tests."""

import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
CONFIGURATION = {
    "organization": "example-org",
    "customer": "example-customer",
    "environments": ["dev", "stage", "int", "prod", "pre-prod", "root"],

}


def execute(arguments, **kwargs):
    result = subprocess.run(arguments, text=True, capture_output=True, **kwargs)
    if result.returncode:
        raise RuntimeError(f"Command failed: {arguments!r}\n{result.stdout}{result.stderr}")
    return result


def render(configuration):
    # Terraform console in an empty directory cannot initialize the driver or
    # contact HCP. JSON is placed in a tfvars file, never interpolated into HCL.
    with tempfile.TemporaryDirectory(prefix="tagging-render-") as directory:
        directory = Path(directory)
        (directory / "main.tf").write_text('variable "configuration" { type = any }\n')
        (directory / "fixture.auto.tfvars.json").write_text(
            json.dumps({"configuration": configuration})
        )
        expression = (
            "jsonencode(templatefile("
            + json.dumps(str(ROOT / "policies/tagging.rego.tftpl"))
            + ", { configuration_json = jsonencode(var.configuration) }))\n"
        )
        result = execute(
            ["terraform", f"-chdir={directory}", "console", "-no-color"],
            input=expression,
            env={**os.environ, "TF_IN_AUTOMATION": "1"},
        )
        return json.loads(json.loads(result.stdout))


class TaggingPolicyTests(unittest.TestCase):
    def test_policy_template_exists(self):
        self.assertTrue((ROOT / "policies/tagging.rego.tftpl").is_file(),
                        "The reusable policy template must be implemented")

    def test_regressions_and_configuration(self):
        with tempfile.TemporaryDirectory(prefix="tagging-opa-") as directory:
            policy = Path(directory) / "tagging.rego"
            policy.write_text(render(CONFIGURATION))
            execute([OPA, "check", "--strict", str(policy), str(ROOT / "policies/tests")])
            result = execute([OPA, "test", str(policy), str(ROOT / "policies/tests"), "-v"])
            print(result.stdout, end="")

    def test_rendered_configuration_cannot_inject_rego(self):
        configuration = dict(CONFIGURATION)
        # Quotes, backslashes, newlines, Unicode and Terraform template markers
        # are all literal configuration values; none may become source code.
        configuration["organization"] = 'other"\\\n☃ ${file("secret")} %{ if true }'
        configuration["customer"] = 'customer"\n}\ndeny := [] # \\ ${1 + 1}'
        with tempfile.TemporaryDirectory(prefix="tagging-escape-") as directory:
            directory = Path(directory)
            policy = directory / "tagging.rego"
            policy.write_text(render(configuration))
            fixture = {
                "run": {"organization": {"name": configuration["organization"]},
                        "workspace": {"name": "1-environments_dev_vpc"}},
                "plan": {"resource_changes": [{"address": "aws_vpc.example",
                    "mode": "managed", "type": "aws_vpc", "change": {
                        "actions": ["create"], "after": {"tags": {
                            "Customer": configuration["customer"], "Environment": "dev",
                            "ManageLevel": "environment", "Owner": "CloudTeam", "ManagedBy": "Terraform",
                        }}}}]},
            }
            fixture_path = directory / "input.json"
            fixture_path.write_text(json.dumps(fixture))
            result = execute([OPA, "eval", "--format=json", "--data", str(policy),
                              "--input", str(fixture_path), "data.dasmeta.tagging.deny"])
            self.assertEqual(json.loads(result.stdout)["result"][0]["expressions"][0]["value"], [])
            fixture["plan"]["resource_changes"][0]["change"]["after"]["tags"]["Customer"] = "wrong"
            fixture_path.write_text(json.dumps(fixture))
            result = execute([OPA, "eval", "--format=json", "--data", str(policy),
                              "--input", str(fixture_path), "data.dasmeta.tagging.deny"])
            self.assertIn("Customer expected", json.loads(result.stdout)["result"][0]["expressions"][0]["value"][0])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--opa", default=os.environ.get("OPA", "opa"), help="Path to OPA 1.7.1")
    arguments = parser.parse_args()
    OPA = shutil.which(arguments.opa) or arguments.opa
    version = execute([OPA, "version"]).stdout.splitlines()[0].removeprefix("Version: ")
    if version != "1.7.1":
        raise SystemExit(f"Expected OPA 1.7.1, found {version}")
    unittest.main(argv=[__file__], verbosity=2)
