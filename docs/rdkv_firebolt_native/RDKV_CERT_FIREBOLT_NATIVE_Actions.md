## TestScript Name
RDKV_CERT_FIREBOLT_NATIVE_Actions

## Table of Contents

1. [Objective](#objective)
2. [Plugin Pre-conditions](#plugin-pre-conditions)
3. [Test Cases](#test-cases)
   - [Actions_intent](#actions_intent)
   - [Actions_onIntent](#actions_onintent)
   - [Actions_onIntentChanged](#actions_onintentchanged)
   - [Actions_start](#actions_start)
4. [Plugin Post-conditions](#plugin-post-conditions)
5. [Test Attributes](#test-attributes)

## Objective

The `Firebolt::Actions` interface exposes the intent the app was started with, intent event subscriptions, and the ability to hand an intent to another app. It is run on-device via the `firebolt-native` GoogleTest binary over a Firebolt WebSocket connection.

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

### Plugin Pre-condition 5: Configure_Yaml_Parameters

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Configure start action | Set `actions.startAction` in the device YAML config (used when the SDK describes an intent as an action). `Video_Accelerator.yaml` provides `home` | Verify that `actions.startAction` is set; if it is not set (structured-intent SDK), the `Actions_start` test skips the `start()` call and only logs a message |
| 2 | Configure start source | Optionally set `actions.startSource` (the intent context source). `Video_Accelerator.yaml` provides `device` | Verify that the value, if set, is sent as the source of the intent; if it is not set, no context source is sent |
| 3 | Configure start intent | Set `actions.startIntent` to the intent as JSON text (used only when the SDK describes an intent as JSON text). `Video_Accelerator.yaml` provides `{"action":"home","context":{"source":"device"}}` | Verify that `actions.startIntent` is set; if it is not set (JSON-text SDK), the `Actions_start` test skips the `start()` call and only logs a message |
| 4 | Configure handler app | Optionally set `actions.handlerAppId` (the app that should handle the intent). It is not present in `Video_Accelerator.yaml` | Verify that the value, if set, is passed as the handler app ID; if it is not set, no handler is named |

Note: `start()` hands an intent to another app and can change what is shown on the screen, which is why it is only called when the intent is configured.

## Test Cases

<a id="actions_intent"></a>
### TestCase Name
Actions_intent

### TestCase ID
FIREBOLT_NATIVE_ACTIONS_01

### TestCase Objective
Verify that the intent the app was started with can be read, is not empty, and has a non-empty context source when a context is present

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Actions interface | Verify that the interface is created successfully |
| 2 | Get intent | Invoke `intent()` on the Actions interface. If the call fails with error code `-32602` (cannot parse response data, returned by the platform when no intent has been delivered and the intent is empty), the test records a failed check named `call` with the message `intent is empty: expected an 'action' field in 'intent'`, logs `{"intentId": 0, "intent": {}}` and ends. The code comment calls this answer expected, but the code makes the test fail in this case | Verify that the API call succeeds and returns the intent; the API must not return error `-32602` and no other error |
| 3 | Log intent ID | Log the returned intent ID | Verify that the intent ID is logged |
| 4 | Log intent | Log the action (or the intent JSON text, shortened to 80 characters, on SDKs that describe the intent as JSON text) | Verify that the value is logged |
| 5 | Check intent is not empty | Check the action (or intent JSON text) returned by the API | Verify that the action or intent text is not empty |
| 6 | Check context source is not empty | Only when the returned intent has a context: check its source value. This step is skipped when the intent has no context | Verify that the context source is not empty |

---

<a id="actions_onintent"></a>
### TestCase Name
Actions_onIntent

### TestCase ID
FIREBOLT_NATIVE_ACTIONS_02

### TestCase Objective
Verify that a listener for the intent event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Actions interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnIntent()` with a callback that ignores the event | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="actions_onintentchanged"></a>
### TestCase Name
Actions_onIntentChanged

### TestCase ID
FIREBOLT_NATIVE_ACTIONS_03

### TestCase Objective
Verify that a listener for the intent changed event (the alternate name of the intent event) can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Actions interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnIntentChanged()` with a callback that ignores the event | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="actions_start"></a>
### TestCase Name
Actions_start

### TestCase ID
FIREBOLT_NATIVE_ACTIONS_04

### TestCase Objective
Verify that, when an intent is configured in the YAML file, the platform accepts the intent passed to `start()`

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Actions interface | Verify that the interface is created successfully |
| 2 | Read configuration | Read `actions.startIntent`, `actions.startAction`, `actions.startSource` and `actions.handlerAppId` from the YAML config | Verify that the values are read; missing keys are treated as empty |
| 3 | Check intent is configured | Check that `actions.startAction` is set (SDK that describes an intent as an action) or that `actions.startIntent` is set (SDK that describes an intent as JSON text). If it is not set, log which key is missing and end the test without calling `start()` | Verify that the intent is configured; if it is not, the message is logged and the platform call is skipped without a failure |
| 4 | Build intent | Build the intent: the JSON text from `actions.startIntent`, or an action from `actions.startAction` with `actions.startSource` as the context source when that value is set. The handler app ID is used only when `actions.handlerAppId` is set | Verify that the intent is built from the configured values |
| 5 | Start intent | Invoke `start()` with the intent and the optional handler app ID. This hands the intent to another app and can change what is shown on the device | Verify that the API call succeeds and the platform accepts the intent |

## Plugin Post-conditions

### Plugin Post-condition 1: Disconnect_From_Firebolt

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Disconnect | Disconnect from the Firebolt endpoint | Verify that the disconnect from the Firebolt endpoint succeeds |

## Test Attributes

**Supported Models** : Video_Accelerator, RPI-Client

**Estimated duration** : 4 mins

**Priority** : High

**Release Version** : M155

<div align="right"><a href="#testscript-name">Go to Top</a></div>
