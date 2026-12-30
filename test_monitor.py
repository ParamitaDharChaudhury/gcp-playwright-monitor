import json
import subprocess
import sys


def test_monitor_script_outputs_valid_json():
    """Verify monitor.py executes cleanly and logs valid structured JSON."""
    result = subprocess.run(
        [sys.executable, "monitor.py"],
        capture_output=True,
        text=True,
        check=True,
    )
    output_lines = [line for line in result.stdout.strip().splitlines() if line]
    assert len(output_lines) >= 1, "Expected JSON log output from monitor.py"

    payload = json.loads(output_lines[-1])
    assert payload["severity"] == "INFO"
    assert payload["status_code"] == 200
    assert payload["result"] == "SUCCESS"
    assert payload["item"]
    assert payload["price"].startswith("£")
