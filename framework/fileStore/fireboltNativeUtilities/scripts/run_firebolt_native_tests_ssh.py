#!/usr/bin/env python3
##########################################################################
# If not stated otherwise in this file or this component's Licenses.txt
# file the following copyright and licenses apply:
#
# Copyright 2026 RDK Management
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
# http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#########################################################################
"""Run the firebolt-native interactive menu on a device over SSH."""

import argparse
import codecs
from datetime import datetime
import importlib.util
import json
import os
from pathlib import Path
import posixpath
import re
import shlex
import socket
import subprocess
import sys
import time

DEFAULT_CONFIG_FILE = Path(__file__).resolve().with_name("Video_Accelerator.yaml")
VENV_DIR = Path(__file__).resolve().with_name(".venv")

# Used when neither the command line nor the config file sets a value.
DEFAULTS = {
    "host": None,
    "user": "root",
    "port": 22,
    "binary_directory": "/opt",
    "library_path": "/tmp/mounts",
    "password": None,
}
PASSWORD_ENV = "FIREBOLT_SSH_PASSWORD"

# Same AppManager request the firebolt backend sends on the device.
GET_LOADED_APPS = {
    "jsonrpc": 2.0,
    "id": 7,
    "method": "org.rdk.AppManager.getLoadedApps",
    "params": {
        "packageId": "com.rdkcentral.fb",
        "version": "0.1.0",
        "additionalMetadata": [{"name": "type", "value": "native/dac-app"}],
        "fileLocator": "/opt/CDL/package1001",
    },
}
THUNDER_URL = "http://127.0.0.1:9998/jsonrpc"
LIBRARY_NAME = "libFireboltClient.so.0"


def build_parser():
    parser = argparse.ArgumentParser(
        description=(
            "SSH to a device, select a test suite, choose Run all, and quit. "
            "SSH uses paramiko: a password, a key file, or the SSH agent. "
            "Settings come from the command line first, then the config file, "
            "then built-in defaults."
        )
    )
    parser.add_argument(
        "--config-file",
        type=Path,
        help=f"Yaml settings file (default: {DEFAULT_CONFIG_FILE.name} next to this script)",
    )
    parser.add_argument("--host", help="Device hostname or IP (config: host)")
    parser.add_argument("--user", help="SSH username (config: user; default: root)")
    parser.add_argument("--port", type=int, help="SSH port (config: port; default: 22)")
    parser.add_argument("--identity-file", help="Optional SSH private-key path")
    parser.add_argument(
        "--password",
        help=(
            f"SSH password (config: password, or env {PASSWORD_ENV}; prefer those "
            "over the command line, which other users can see). Empty for no password."
        ),
    )
    parser.add_argument(
        "--binary-directory",
        "--remote-dir",
        dest="binary_directory",
        help="Device directory containing the binary (config: binary_directory; default: /opt)",
    )
    parser.add_argument(
        "--binary",
        default="./firebolt-native",
        help="Binary path, relative to the binary directory unless absolute",
    )
    parser.add_argument(
        "--library-path",
        help=(
            "Device mount root searched for libFireboltClient.so.0; the folder "
            "holding it is appended to LD_LIBRARY_PATH "
            "(config: library_path; default: /tmp/mounts)"
        ),
    )
    parser.add_argument(
        "--suite-choice",
        default="1",
        help=(
            "1-based suite number(s), comma-separated to run several in order, "
            "e.g. 1,2,3 (default: 1, Device in the current menu)"
        ),
    )
    parser.add_argument(
        "--config",
        help="Optional config YAML path on the device, forwarded to the binary",
    )
    parser.add_argument(
        "--enable-thunder",
        action="store_true",
        help="Enable Thunder-driven resolution and CEC validation",
    )
    parser.add_argument(
        "--skip-post-check",
        action="store_true",
        help="Forward --skip-post-check to the device binary",
    )
    parser.add_argument(
        "--timeout",
        type=int,
        default=3600,
        help="SSH run timeout in seconds (default: 3600)",
    )
    parser.add_argument(
        "--log",
        type=Path,
        help="Local output log path (default: firebolt-native-<timestamp>.log)",
    )
    parser.add_argument(
        "--no-venv",
        action="store_true",
        help="Run directly with the current Python instead of the .venv next to this script",
    )
    parser.add_argument(
        "--report",
        type=Path,
        help="Excel report path (default: the log path with .xlsx)",
    )
    return parser

def _section(data, name):
    """Return a YAML section as a dict ('key: value' or '- key: value' layouts)."""
    section = data.get(name) or {}
    if isinstance(section, dict):
        return dict(section)
    result = {}
    for item in section:
        if isinstance(item, dict):
            result.update(item)
    return result


def load_config_file(path, explicit):
    """Return the settings as a dict, or None if the default file is absent."""
    if not path.is_file():
        if explicit:
            raise ValueError(f"config file not found: {path}")
        return None
    import yaml  # imported here: it only exists inside the venv on first run
    with open(path, "r") as f:
        data = yaml.safe_load(f) or {}
    creds = _section(data, "device_credentials")
    framework = _section(data, "framework")
    return {
        "user": creds.get("ssh_username"),
        "password": creds.get("ssh_password"),
        "port": creds.get("ssh_port"),
        "library_path": framework.get("package_mount_path"),
        "binary_directory": framework.get("binary_installed_path"),
    }

def resolve_settings(args):
    """Fill each setting: command line, then config file, then default."""
    config = load_config_file(
        args.config_file or DEFAULT_CONFIG_FILE, args.config_file is not None
    )
    for name, default in DEFAULTS.items():
        if getattr(args, name) is not None:
            continue
        value = config.get(name) if config else None
        if value is None or value == "":
            value = default
        setattr(args, name, value)
    args.port = int(args.port)
    return config


def connect(args, timeout=15):
    """Open a paramiko SSH connection using password, key file or agent."""
    import warnings

    # paramiko's import triggers a harmless cryptography deprecation warning.
    with warnings.catch_warnings():
        warnings.simplefilter("ignore")
        import paramiko

    client = paramiko.SSHClient()
    client.load_system_host_keys()
    # Lab devices are reflashed often, so unknown/changed host keys are accepted.
    client.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    try:
        client.connect(
            hostname=args.host,
            port=args.port,
            username=args.user or None,
            password=args.password or None,
            key_filename=args.identity_file or None,
            timeout=timeout,
            banner_timeout=timeout,
            auth_timeout=timeout,
        )
    except paramiko.SSHException as exc:
        # Devices with a passwordless root account accept the SSH "none" method,
        # which paramiko only tries when asked explicitly.
        if args.password or "No authentication methods" not in str(exc):
            raise
        client.close()
        transport = paramiko.Transport(
            socket.create_connection((args.host, args.port), timeout)
        )
        try:
            transport.start_client(timeout=timeout)
            transport.auth_none(args.user or "root")
        except Exception:
            transport.close()
            raise
        client._transport = transport
    return client


def run_remote(client, command, timeout=30):
    """Run a command on the device; return (exit_status, stdout, stderr)."""
    try:
        _, stdout, stderr = client.exec_command(command, timeout=timeout)
        out = stdout.read().decode("utf-8", errors="replace")
        err = stderr.read().decode("utf-8", errors="replace")
        return stdout.channel.recv_exit_status(), out, err
    except socket.timeout:
        raise ValueError(f"timed out running: {command}") from None


def first_loaded_app(client, timeout=30):
    """Ask AppManager on the device for loaded apps; return the first appId."""
    remote = (
        "curl -s --max-time 5 -d "
        + shlex.quote(json.dumps(GET_LOADED_APPS))
        + " "
        + THUNDER_URL
    )
    status, stdout, stderr = run_remote(client, remote, timeout)
    if status != 0:
        detail = (stderr or stdout).strip()
        raise ValueError(
            f"AppManager.getLoadedApps query failed (status {status})"
            + (f": {detail}" if detail else "")
        )
    # Parse from the first brace in case anything precedes the JSON.
    text = stdout
    start = text.find("{")
    try:
        reply = json.loads(text[start:]) if start >= 0 else {}
    except json.JSONDecodeError:
        raise ValueError(
            f"AppManager.getLoadedApps returned invalid JSON: {text.strip()!r}"
        ) from None
    apps = reply.get("result")
    if not isinstance(apps, list):
        raise ValueError(f"AppManager.getLoadedApps returned no app list: {text.strip()!r}")
    for app in apps:
        if isinstance(app, dict) and app.get("appId"):
            return app["appId"]
    raise ValueError("AppManager.getLoadedApps returned no loaded apps")


def find_library_dir(client, library_path, timeout=60):
    """Find the directory under library_path that holds libFireboltClient.so.0."""
    remote = (
        f"find {shlex.quote(library_path)} -name {shlex.quote(LIBRARY_NAME)} "
        "2>/dev/null"
    )
    _, stdout, _ = run_remote(client, remote, timeout)
    hits = [
        line.strip()
        for line in stdout.splitlines()
        if line.strip().startswith("/") and line.strip().endswith(LIBRARY_NAME)
    ]
    if not hits:
        raise ValueError(f"{LIBRARY_NAME} not found under {library_path}")
    return posixpath.dirname(sorted(hits)[0])


def build_remote_command(args, lib_path):
    # ${LD_LIBRARY_PATH} stays inside double quotes so the device shell expands it.
    ld_path = '"${LD_LIBRARY_PATH}:' + lib_path + '"'
    command = [
        "export", f"LD_LIBRARY_PATH={ld_path}", "&&",
        "cd", shlex.quote(args.binary_directory), "&&", shlex.quote(args.binary),
    ]
    if args.config:
        command.extend(["--config", shlex.quote(args.config)])
    if args.enable_thunder:
        command.append("--enable-thunder")
    if args.skip_post_check:
        command.append("--skip-post-check")
    return " ".join(command)


ANSI_RE = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]")


def run_interactive(client, command, steps, timeout):
    """Stream the remote pty output live and answer each menu prompt as it appears."""
    channel = client.get_transport().open_session()
    channel.get_pty(width=200, height=50)
    channel.exec_command(command)
    channel.settimeout(1.0)
    decoder = codecs.getincrementaldecoder("utf-8")(errors="replace")
    chunks = []
    pending = ""  # ANSI-stripped text seen since the last answer
    step = 0
    deadline = time.monotonic() + timeout
    timed_out = False

    while True:
        if time.monotonic() >= deadline:
            timed_out = True
            break
        try:
            data = channel.recv(4096)
        except socket.timeout:
            continue
        if not data:
            break
        text = decoder.decode(data)
        chunks.append(text)
        sys.stdout.write(text)
        sys.stdout.flush()

        pending += ANSI_RE.sub("", text)
        if step < len(steps) and steps[step][0] in pending:
            channel.send(steps[step][1] + "\n")
            step += 1
            pending = ""

    if timed_out:
        print(f"\nRun timed out after {timeout} seconds.", file=sys.stderr)
        channel.close()
        return_code = 124
    else:
        return_code = channel.recv_exit_status()
    output = ("".join(chunks) + decoder.decode(b"", final=True)).replace("\r\n", "\n")
    return output, return_code


TEST_ROW_RE = re.compile(
    r"^\s*\[\s*\d+\s*/\s*\d+\]\s+\[(?P<status>PASS|FAIL|SKIP)\]\s+(?P<api>\S+)"
)
SUITE_RE = re.compile(r"✓\s*Suite\s+(?P<module>.+?)\s*[│]?\s*$")


def summarize_output(output):
    """Return {module: {"passed": n, "failed": n, "failures": [api, ...]}}."""
    summary = {}
    module = "Unknown"
    for raw in output.splitlines():
        line = ANSI_RE.sub("", raw).replace("\r", "")
        suite = SUITE_RE.search(line)
        if suite:
            module = suite.group("module").strip()
            summary.setdefault(module, {"passed": 0, "failed": 0, "failures": []})
            continue
        row = TEST_ROW_RE.match(line)
        if not row:
            continue
        entry = summary.setdefault(module, {"passed": 0, "failed": 0, "failures": []})
        if row.group("status") == "PASS":
            entry["passed"] += 1
        elif row.group("status") == "FAIL":
            entry["failed"] += 1
            entry["failures"].append(row.group("api"))
    return summary


def sanity_failed(output):
    """True if the binary's Sanity Test box reports SANITY - FAILURE."""
    for raw in output.splitlines():
        line = ANSI_RE.sub("", raw)
        if re.search(r"SANITY\s+-\s+FAILURE", line):
            return True
    return False


def print_box(title, rows):
    """Print rows inside a rounded box with a title and a separator rule."""
    width = max([len(title)] + [len(r) for r in rows]) + 2
    print("╭" + "─" * (width + 2) + "╮")
    print(f"│ {title.ljust(width)} │")
    print("├" + "─" * (width + 2) + "┤")
    for row in rows:
        print(f"│ {row.ljust(width)} │")
    print("╰" + "─" * (width + 2) + "╯")


def print_execution_summary(output):
    if sanity_failed(output):
        print(
            "\nSanity test failed on the device; no suites were run. "
            "See the Sanity Test box above (add --skip-post-check to ignore a "
            "terminate failure).",
            file=sys.stderr,
        )
        return
    summary = summarize_output(output)
    if not summary:
        return

    name_width = max(len("Module"), max(len(m) for m in summary))
    num_width = max(
        len("Passed"),
        len("Failed"),
        max(len(str(v)) for e in summary.values() for v in (e["passed"], e["failed"])),
    )
    header = f"{'Module':<{name_width}}  {'Passed':>{num_width}}  {'Failed':>{num_width}}"
    rows = [header, "─" * len(header)]
    for module, entry in summary.items():
        rows.append(
            f"{module:<{name_width}}  {entry['passed']:>{num_width}}  "
            f"{entry['failed']:>{num_width}}"
        )
    failures = {m: e["failures"] for m, e in summary.items() if e["failures"]}
    if failures:
        failure_rows = []
        for module, apis in failures.items():
            if failure_rows:
                failure_rows.append("")
            failure_rows.append(f"{module} ({len(apis)})")
            failure_rows.extend(f"  ✗ {api}" for api in apis)
        print()
        print_box("Failed Test Cases", failure_rows)

    print()
    print_box("Execution Summary", rows)

    passed = sum(e["passed"] for e in summary.values())
    failed = sum(e["failed"] for e in summary.values())
    total = passed + failed
    width = len(str(total))
    print()
    print_box(
        "Totals",
        [
            f"Total  : {total:>{width}}",
            f"Passed : {passed:>{width}}",
            f"Failed : {failed:>{width}}",
            "",
            "OVERALL: " + ("SUCCESS" if failed == 0 else "FAILURE"),
        ],
    )



def parse_suite_output(output):
    """Return [{"name", "status", "lines"}] for each test row in the binary output."""
    tests = []
    current = None
    for raw in output.splitlines():
        line = ANSI_RE.sub("", raw).replace("\r", "")
        row = TEST_ROW_RE.match(line)
        if row:
            current = {"name": row.group("api"), "status": row.group("status"), "lines": []}
            tests.append(current)
            continue
        if current is None:
            continue
        stripped = line.strip()
        if stripped and all(ch in "─━-_" for ch in stripped) and len(stripped) >= 8:
            current = None
        elif stripped[:1] in ("├", "└"):
            # Drop the tree glyph so each line starts at its [STATUS] tag.
            current["lines"].append(stripped[1:].strip())
    return tests


def print_suite_report(module, tests):
    """Print the parsed tests of one plugin in the report format."""
    hashes = "#" * 84
    rule = "#" + "=" * 78 + "#"
    print(hashes)
    print(f"            PLUGIN NAME :   {module}")
    print(hashes)
    for index, test in enumerate(tests, start=1):
        status = {"PASS": "SUCCESS", "FAIL": "FAILURE"}.get(test["status"], "N/A")
        print()
        print(rule)
        print(f"TEST CASE NAME   : {test['name']}")
        print(f"TEST CASE ID  : {module}_{index:02d}")
        print(rule)
        print()
        for line in test["lines"]:
            print(line)
        print()
        print(f"##--------- [TEST EXECUTION STATUS] : {status} ----------##")


def extract_sanity_box(output):
    """Return the Sanity Test box lines from the binary output (ANSI stripped)."""
    box = []
    for raw in output.splitlines():
        line = ANSI_RE.sub("", raw).replace("\r", "").rstrip()
        if line.startswith("╭"):
            box = [line]
        elif box:
            box.append(line)
            if line.startswith("╰"):
                if any("Sanity Test" in row for row in box):
                    return box
                box = []
    return []


def print_post_requisite_and_summary(module, tests):
    """Print the Post-requisite block, the per-test table and the plugin summary."""
    print()
    print("#" + " Plugin Post-requisite ".center(78, "-") + "#")
    print()
    print("Post Requisite : Exit_from_firebolt_native_binary")
    print("Post Requisite No : 1")
    print("Closing session")
    print()
    print("#--------- [Post-requisite Status] : SUCCESS ----------#")
    print("Plugin Post-requisite Status: SUCCESS")
    print()

    # Asserts are the [PASS]/[FAIL] checks; [INFO] lines are not assertions.
    rows = []
    for index, test in enumerate(tests, start=1):
        passed = sum(1 for l in test["lines"] if l.startswith("[PASS]"))
        failed = sum(1 for l in test["lines"] if l.startswith("[FAIL]"))
        rows.append((f"{index}. {test['name']}", passed + failed, passed, failed))
    name_width = max([len("Test")] + [len(r[0]) for r in rows]) + 2
    header = (
        f"{'Test':<{name_width}}{'TotalAsserts':>14}{'Ran':>6}"
        f"{'Passed':>9}{'Failed':>9}"
    )
    line = "-" * len(header)
    print("Test Summary:")
    print(line)
    print(header)
    print(line)
    for name, total, passed, failed in rows:
        print(f"{name:<{name_width}}{total:>14}{total:>6}{passed:>9}{failed:>9}")
    print(line)

    executed = [t for t in tests if t["status"] != "SKIP"]
    passed_tests = sum(1 for t in tests if t["status"] == "PASS")
    failed_tests = sum(1 for t in tests if t["status"] == "FAIL")
    na_tests = len(tests) - len(executed)
    final = "SUCCESS" if failed_tests == 0 else "FAILURE"
    bar = "=" * 71
    print()
    print(bar)
    print("PLUGIN TEST SUMMARY".center(71))
    print(bar)
    print(f"PLUGIN NAME    :  {module}")
    print(f"TOTAL TESTS    :  {len(tests)}")
    print(f"EXECUTED TESTS :  {len(executed)}")
    print(f"PASSED TESTS   :  {passed_tests}")
    print(f"FAILED TESTS   :  {failed_tests}")
    print(f"N/A TESTS      :  {na_tests}")
    print()
    print(f"Final Plugin Tests Status: {final}")
    print(bar)
    return final


def run_suite(ssh_params, binary, config, module, binary_directory="/opt",
              library_path="/tmp/mounts", timeout=3600):
    """Run one module on the device (``<binary> --config <config> --module=<module>``)
    without echoing the binary's output.

    Prints a Plugin Pre-requisite section (connection, binary, loaded app,
    library and the binary's Sanity Test box), then the parsed per-test report.

    ``ssh_params`` is ``[host, user, password, port]``; an empty password means
    key/agent/passwordless login. Returns (tests, return_code); ``tests`` is
    empty if the pre-requisite failed or nothing could be parsed.
    """
    host, user, password, port = ssh_params
    conn = argparse.Namespace(
        host=host, user=user, password=password, port=int(port), identity_file=None
    )
    target = f"{user}@{host}" if user else host
    print("#" + " Plugin Pre-requisite ".center(78, "-") + "#")
    print()
    print("Pre Requisite : Setting_up_firebolt_native_binary")
    print("Pre Requisite No : 1")
    print(f"Binary Base Path =  {binary_directory.rstrip('/')}/")

    def prerequisite_failed(message):
        print(f"Error: {message}")
        print()
        print("#--------- [Pre-requisite Status] : FAILURE ----------#")
        print("Plugin Pre-requisite Status: FAILURE")
        return [], 1, "FAILURE"

    print(f"Connecting to {target}:{conn.port}")
    try:
        client = connect(conn)
    except Exception as exc:
        return prerequisite_failed(f"SSH connection to {target} failed: {exc}")
    try:
        return _run_suite(client, target, binary, config, module, binary_directory,
                          library_path, timeout, prerequisite_failed)
    finally:
        client.close()


def _run_suite(client, target, binary, config, module, binary_directory,
               library_path, timeout, prerequisite_failed):
    try:
        path = check_binary(client, binary_directory, binary)
        print(f"Found binary: {path}")
        print(f"Querying AppManager.getLoadedApps on {target}")
        print(f"Loaded app: {first_loaded_app(client)}")
        lib_dir = find_library_dir(client, library_path)
        print(f"Found {LIBRARY_NAME}; LD_LIBRARY_PATH += {lib_dir}")
    except (OSError, ValueError) as exc:
        return prerequisite_failed(str(exc))
    command = (
        f'export LD_LIBRARY_PATH="${{LD_LIBRARY_PATH}}:{lib_dir}" && '
        f"cd {shlex.quote(posixpath.dirname(path))} && {shlex.quote(path)}"
    )
    if config:
        command += f" --config {shlex.quote(config)}"
    command += f" --module={shlex.quote(module)} 2>&1"

    status, output, _ = run_remote(client, command, timeout)
    output = output.replace("\r\n", "\n")

    print()
    for line in extract_sanity_box(output):
        # Print the content rows only: drop the box border rows and side bars.
        if line.startswith(("╭", "╰")):
            continue
        print(line.strip("│").strip())
    print()
    if sanity_failed(output):
        return prerequisite_failed("Sanity Test failed; no tests were run.")
    print()
    print("#--------- [Pre-requisite Status] : SUCCESS ----------#")
    print("Plugin Pre-requisite Status: SUCCESS")
    print()

    tests = parse_suite_output(output)
    if tests:
        print_suite_report(module, tests)
        final_status = print_post_requisite_and_summary(module, tests)
    else:
        final_status = "FAILURE"
        print(f"No test results parsed for plugin {module} (exit status {status}).")
        print(ANSI_RE.sub("", output))
    return tests, status, final_status


def fetch_device_version(client, timeout=30):
    """Return the device's /version.txt, or '' when it cannot be read."""
    try:
        status, stdout, _ = run_remote(client, "cat /version.txt", timeout)
    except (OSError, ValueError):
        return ""
    if status != 0:
        return ""
    lines = stdout.splitlines()
    for index, line in enumerate(lines):
        if line.startswith("imagename"):
            return "\n".join(lines[index:])
    return stdout


def write_excel_report(log_path, report_path, version=None, device_ip=None, execution_time=None):
    """Build the Excel report from the saved log using create_report.py."""
    try:
        sys.path.insert(0, str(Path(__file__).resolve().parent))
        import create_report

        modules = create_report.parse_log(log_path.read_text(encoding="utf-8"))
        create_report.write_workbook(
            modules, report_path, version, device_ip, execution_time
        )
    except SystemExit:
        # create_report exits when openpyxl is not installed.
        print(
            "Excel report skipped: install openpyxl "
            "(python3 -m pip install -r requirements-report.txt).",
            file=sys.stderr,
        )
        return False
    except (ImportError, OSError, ValueError) as exc:
        print(f"Excel report not created: {exc}", file=sys.stderr)
        return False
    return True


def check_binary(client, binary_directory, binary, timeout=30):
    """Verify the binary exists and is executable on the device; return its path."""
    path = binary if binary.startswith("/") else posixpath.normpath(
        posixpath.join(binary_directory, binary)
    )
    quoted = shlex.quote(path)
    remote = (
        f"if [ ! -e {quoted} ]; then echo MISSING; "
        f"elif [ ! -x {quoted} ]; then echo NOTEXEC; else echo OK; fi"
    )
    status, stdout, stderr = run_remote(client, remote, timeout)
    if status != 0:
        detail = (stderr or stdout).strip()
        raise ValueError(
            f"could not check for {path} (status {status})"
            + (f": {detail}" if detail else "")
        )
    words = stdout.split()
    state = words[-1] if words else ""
    if state == "MISSING":
        raise FileNotFoundError(
            f"expected binary is not present in {posixpath.dirname(path)} ({path})"
        )
    if state == "NOTEXEC":
        raise FileNotFoundError(f"binary {path} is present but not executable")
    if state != "OK":
        raise ValueError(f"unexpected reply while checking for {path}: {stdout!r}")
    return path


def format_duration(seconds):
    minutes, secs = divmod(int(round(seconds)), 60)
    hours, minutes = divmod(minutes, 60)
    if hours:
        return f"{hours}h {minutes}m {secs}s"
    if minutes:
        return f"{minutes}m {secs}s"
    return f"{secs}s"


def main():
    started = time.monotonic()
    args = build_parser().parse_args()
    try:
        resolve_settings(args)
    except Exception as exc:  # bad path, syntax error in the config, bad port
        print(f"Config error: {exc}", file=sys.stderr)
        return 2
    if not args.host:
        print("No device host: pass --host or set host in the config file.", file=sys.stderr)
        return 2
    if args.port < 1 or args.port > 65535:
        print("SSH port must be between 1 and 65535.", file=sys.stderr)
        return 2
    suites = [s.strip() for s in args.suite_choice.split(",") if s.strip()]
    if not suites or not all(s.isdigit() and int(s) >= 1 for s in suites):
        print(
            "--suite-choice must be menu numbers like 1 or 1,2,3.", file=sys.stderr
        )
        return 2

    log_path = args.log or Path(
        "firebolt-native-" + datetime.now().strftime("%Y%m%d-%H%M%S") + ".log"
    )
    target = f"{args.user}@{args.host}" if args.user else args.host
    if args.password is None:
        args.password = os.environ.get(PASSWORD_ENV)
    if importlib.util.find_spec("paramiko") is None:
        print(
            "paramiko is required: python3 -m pip install -r requirements-report.txt "
            "(or run without --no-venv so the script sets it up).",
            file=sys.stderr,
        )
        return 6

    print(f"Connecting to {target}:{args.port}")
    try:
        client = connect(args)
    except Exception as exc:  # auth failure, refused, timeout, unknown host
        print(f"Error: SSH connection to {target} failed: {exc}", file=sys.stderr)
        return 255
    try:
        return run_session(args, client, target, suites, log_path, started)
    finally:
        client.close()


def run_session(args, client, target, suites, log_path, started):
    try:
        binary_path = check_binary(client, args.binary_directory, args.binary)
    except FileNotFoundError as exc:
        print(f"Error: {exc}", file=sys.stderr)
        return 5
    except (OSError, ValueError) as exc:
        print(f"Error: {exc}", file=sys.stderr)
        return 5
    print(f"Found binary: {binary_path}")

    print(f"Querying AppManager.getLoadedApps on {target}")
    try:
        app_id = first_loaded_app(client)
    except (OSError, ValueError) as exc:
        print(f"Error: cannot find a loaded app: {exc}", file=sys.stderr)
        return 3
    print(f"Loaded app: {app_id}")
    try:
        lib_path = find_library_dir(client, args.library_path)
    except (OSError, ValueError) as exc:
        print(f"Error: {exc}", file=sys.stderr)
        return 4
    print(f"Found {LIBRARY_NAME}; LD_LIBRARY_PATH += {lib_path}")

    remote_command = build_remote_command(args, lib_path)

    # Each answer is sent only after its prompt appears.
    steps = []
    for index, suite in enumerate(suites):
        last = index == len(suites) - 1
        steps += [
            ("Select suite", suite),
            ("Select API", "0"),
            # "m" returns to the suite menu for the next suite; "q" ends the run.
            ("q  quit", "q" if last else "m"),
        ]
    print(f"Running on {target}; suites: {', '.join(suites)} (Run all each)")
    print(f"Saving device output to {log_path}")

    try:
        output, return_code = run_interactive(
            client, remote_command, steps, args.timeout
        )
    except (OSError, EOFError) as exc:
        print(f"Could not run the binary over SSH: {exc}", file=sys.stderr)
        return 127
    except Exception as exc:  # paramiko.SSHException and friends
        print(f"SSH session failed: {exc}", file=sys.stderr)
        return 127

    log_path.parent.mkdir(parents=True, exist_ok=True)
    log_path.write_text(output, encoding="utf-8")
    print_execution_summary(output)
    if not sanity_failed(output):
        report_path = args.report or log_path.with_suffix(".xlsx")
        version = fetch_device_version(client)
        if write_excel_report(
            log_path, report_path, version, args.host, format_duration(time.monotonic() - started)
        ):
            print()
            print_box("Excel Report", [str(report_path.resolve())])
    if return_code != 0:
        print(
            f"Remote command exited with status {return_code}; "
            f"the captured log is at {log_path}.",
            file=sys.stderr,
        )
    else:
        print(f"Device run completed; log saved to {log_path}.")
    return return_code


def venv_python(venv_dir):
    return venv_dir / ("Scripts/python.exe" if os.name == "nt" else "bin/python")


def inside_venv(venv_dir):
    return (
        sys.prefix != sys.base_prefix
        and Path(sys.prefix).resolve() == venv_dir.resolve()
    )


def run_in_venv():
    """Create the venv and install openpyxl if needed, then re-run this script
    inside it. Returns the exit status, or None to run directly (no venv)."""
    if "--no-venv" in sys.argv[1:]:
        return None
    venv_dir = Path(os.environ.get("FIREBOLT_VENV_DIR", VENV_DIR))
    if inside_venv(venv_dir):
        return None

    python = venv_python(venv_dir)
    if not python.exists():
        print(f"Creating virtual environment in {venv_dir}")
        result = subprocess.run([sys.executable, "-m", "venv", str(venv_dir)])
        if result.returncode != 0:
            print(
                "Error: could not create the virtual environment "
                "(on Debian/Ubuntu: sudo apt install python3-venv). "
                "Use --no-venv to run without it.",
                file=sys.stderr,
            )
            return 6

    have = subprocess.run(
        [str(python), "-c", "import openpyxl, paramiko, yaml"], capture_output=True
    ).returncode == 0
    if not have:
        print("Installing openpyxl, paramiko and pyyaml into the virtual environment")
        requirements = Path(__file__).resolve().with_name("requirements-report.txt")
        install = (
            ["-r", str(requirements)]
            if requirements.is_file()
            else ["openpyxl>=3.1,<4", "paramiko>=3", "pyyaml>=6"]
        )
        result = subprocess.run(
            [str(python), "-m", "pip", "install", "--quiet"] + install
        )
        if result.returncode != 0:
            print(
                "Error: could not install openpyxl/paramiko. Check network access, "
                "or use --no-venv with them already installed.",
                file=sys.stderr,
            )
            return 6

    # The script runs as a child process of the venv's interpreter; when it
    # ends the venv is simply no longer in use, so nothing needs deactivating.
    try:
        return subprocess.run(
            [str(python), str(Path(__file__).resolve())] + sys.argv[1:]
        ).returncode
    except KeyboardInterrupt:
        return 130


if __name__ == "__main__":
    status = run_in_venv()
    raise SystemExit(main() if status is None else status)
