## TestScript Name
RDKV_CERT_FIREBOLT_NATIVE_Lifecycle2

## Table of Contents

1. [Objective](#objective)
2. [Plugin Pre-conditions](#plugin-pre-conditions)
3. [Test Cases](#test-cases)
   - [Lifecycle2_state](#lifecycle2_state)
   - [Lifecycle2_onStateChanged](#lifecycle2_onstatechanged)
   - [Lifecycle2_close](#lifecycle2_close)
4. [Plugin Post-conditions](#plugin-post-conditions)
5. [Test Attributes](#test-attributes)

## Objective

The `Firebolt::Lifecycle` interface exposes the current lifecycle state of the app, a state-changed event subscription, and the `close()` request with its close types. It is run on-device via the `firebolt-native` GoogleTest binary over a Firebolt WebSocket connection.

## Plugin Pre-conditions

### Plugin Pre-condition 1: Verify_Firebolt_Native_Binary_Installed

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Check binary | Check that `firebolt-native` exists and is executable at the configured `binary_installed_path` (default `/opt/firebolt-native`) | Verify that the binary exists and has execute permission |

### Plugin Pre-condition 2: Verify_Firebolt_Client_Library_Installed

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Locate library | Find `libFireboltClient.so.0` under `package_mount_path` (default `/tmp/mounts`) and add its directory to `LD_LIBRARY_PATH` | Verify that the shared library is available through `LD_LIBRARY_PATH` |

### Plugin Pre-condition 3: Verify_App_Launched

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Check loaded apps | Get loaded apps from AppManager<br>`curl -s --max-time 5 -d '{"jsonrpc": "2.0", "id": 7, "method": "org.rdk.AppManager.getLoadedApps"}' http://127.0.0.1:9998/jsonrpc` | Verify that at least one `appId` is returned |

### Plugin Pre-condition 4: Sanity_Connect_To_Firebolt

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Connect and disconnect | Connect to the Firebolt endpoint using `FIREBOLT_ENDPOINT` when set, otherwise `ws://127.0.0.1:<firebolt port, default 3473>/?session=<appInstanceId>`, then disconnect | Verify that the sanity test reports `SANITY - SUCCESS` and the disconnect completes cleanly |

## Test Cases

<a id="lifecycle2_state"></a>
### TestCase Name
Lifecycle2_state

### TestCase ID
FIREBOLT_NATIVE_LIFECYCLE2_01

### TestCase Objective
Verify that the lifecycle state can be read, is a recognized state other than terminating, and does not change between consecutive reads

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Lifecycle interface | Verify that the interface is created successfully |
| 2 | Get state | Invoke `state()` on the Lifecycle interface | Verify that the API call succeeds and returns the lifecycle state |
| 3 | Log state | Log the returned state name | Verify that the state is logged |
| 4 | Check state is a recognized value | Check that the returned state is one of `INITIALIZING`, `ACTIVE`, `PAUSED`, `SUSPENDED`, `HIBERNATED` or `TERMINATING` | Verify that the state is one of the defined lifecycle states |
| 5 | Check app is not terminating | Check that the returned state is not `TERMINATING`, because an app that answers the request is still running | Verify that the state is not `TERMINATING` |
| 6 | Get state again | Invoke `state()` a second time | Verify that the API call succeeds |
| 7 | Compare states | Compare the second state with the first | Verify that both reads return the same state |

---

<a id="lifecycle2_onstatechanged"></a>
### TestCase Name
Lifecycle2_onStateChanged

### TestCase ID
FIREBOLT_NATIVE_LIFECYCLE2_02

### TestCase Objective
Verify that a listener for the lifecycle state changed event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Lifecycle interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnStateChanged()` with a callback that ignores the event (no event is triggered or verified) | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="lifecycle2_close"></a>
### TestCase Name
Lifecycle2_close

### TestCase ID
FIREBOLT_NATIVE_LIFECYCLE2_03

### TestCase Objective
Verify that `close()` succeeds for every close type (`DEACTIVATE`, `KILL_REACTIVATE`, `KILL_RELOAD`, `UNLOAD`) and that the app returns to `ACTIVE` after `KILL_REACTIVATE`

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Lifecycle interface | Verify that the interface is created successfully |
| 2 | Close with each close type | Loop over the close types in this order: `DEACTIVATE`, `KILL_REACTIVATE`, `KILL_RELOAD`, `UNLOAD`, and for each one invoke `close()` with that close type. **Note:** this test is destructive on the device. The app is deactivated, killed and reloaded, and finally terminated by `UNLOAD`, which is why it is the last test in the module and `UNLOAD` is the last iteration | Verify that the `close()` call succeeds for every close type |
| 3 | Wait for platform | After each `close()` call, wait 3 seconds to let the platform act | Verify that the wait completes before the state is read |
| 4 | Get state after close | After each wait, invoke `state()` and log the state as `<close type> state`; if the state cannot be read (the app may have been terminated), log `not readable (app may have been terminated)` instead | Verify that the state, or the not-readable message, is logged |
| 5 | Wait for app to become active | Only for `KILL_REACTIVATE`: invoke `state()` up to 20 times, waiting 500 ms after each read that is not `ACTIVE` (up to 10 seconds in total), and stop as soon as the state is `ACTIVE` | Verify that the state returns to `ACTIVE` within 10 seconds after `KILL_REACTIVATE` |

## Plugin Post-conditions

### Plugin Post-condition 1: Disconnect_From_Firebolt

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Disconnect | Disconnect from the Firebolt endpoint | Verify that the disconnect from the Firebolt endpoint succeeds |

## Test Attributes

**Supported Models** : Video_Accelerator, RPI-Client

**Estimated duration** : 3 mins

**Priority** : High

**Release Version** : M155

<div align="right"><a href="#testscript-name">Go to Top</a></div>
