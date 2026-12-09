## TestScript Name
RDKV_CERT_FIREBOLT_NATIVE_Network

## Table of Contents

1. [Objective](#objective)
2. [Plugin Pre-conditions](#plugin-pre-conditions)
3. [Test Cases](#test-cases)
   - [Network_connected](#network_connected)
   - [Network_onConnectedChanged](#network_onconnectedchanged)
4. [Plugin Post-conditions](#plugin-post-conditions)
5. [Test Attributes](#test-attributes)

## Objective

The `Firebolt::Network` interface exposes the network connection state and a change-event subscription. It is run on-device via the `firebolt-native` GoogleTest binary over a Firebolt WebSocket connection.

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

<a id="network_connected"></a>
### TestCase Name
Network_connected

### TestCase ID
FIREBOLT_NATIVE_NETWORK_01

### TestCase Objective
Verify that the device reports a network connection and that the value does not change between consecutive reads

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Network interface | Verify that the interface is created successfully |
| 2 | Get connection state | Invoke `connected()` on the Network interface | Verify that the API call succeeds and returns the connection state |
| 3 | Log connection state | Log the returned state as `connected` or `not connected` | Verify that the value is logged |
| 4 | Check device is connected | Check the returned value (the test device is expected to be online) | Verify that the device is connected |
| 5 | Get connection state again | Invoke `connected()` a second time | Verify that the API call succeeds |
| 6 | Compare values | Compare the second value with the first | Verify that both values are the same |

---

<a id="network_onconnectedchanged"></a>
### TestCase Name
Network_onConnectedChanged

### TestCase ID
FIREBOLT_NATIVE_NETWORK_02

### TestCase Objective
Verify that a listener for the network connected changed event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Network interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnConnectedChanged()` with a callback (a boolean argument) that ignores the event | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

## Plugin Post-conditions

### Plugin Post-condition 1: Disconnect_From_Firebolt

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Disconnect | Disconnect from the Firebolt endpoint | Verify that the disconnect from the Firebolt endpoint succeeds |

## Test Attributes

**Supported Models** : Video_Accelerator, RPI-Client

**Estimated duration** : 1 min

**Priority** : High

**Release Version** : M155
