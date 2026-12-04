## TestScript Name
RDKV_CERT_FIREBOLT_NATIVE_SpeechSynthesis

## Table of Contents

1. [Objective](#objective)
2. [Plugin Pre-conditions](#plugin-pre-conditions)
3. [Test Cases](#test-cases)
   - [SpeechSynthesis_voices](#speechsynthesis_voices)
   - [SpeechSynthesis_onVoicesChanged](#speechsynthesis_onvoiceschanged)
   - [SpeechSynthesis_speak](#speechsynthesis_speak)
   - [SpeechSynthesis_pause](#speechsynthesis_pause)
   - [SpeechSynthesis_resume](#speechsynthesis_resume)
   - [SpeechSynthesis_cancel](#speechsynthesis_cancel)
   - [SpeechSynthesis_onUtteranceEvent](#speechsynthesis_onutteranceevent)
4. [Plugin Post-conditions](#plugin-post-conditions)
5. [Test Attributes](#test-attributes)

## Objective

The `Firebolt::SpeechSynthesis` interface exposes the list of available voices, speaking, pausing, resuming and cancelling utterances, along with voices-changed and utterance event subscriptions. It is run on-device via the `firebolt-native` GoogleTest binary over a Firebolt WebSocket connection. Each test runs in a worker with a 20 second no-progress timeout; a test that hangs is killed and reported as failed.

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

<a id="speechsynthesis_voices"></a>
### TestCase Name
SpeechSynthesis_voices

### TestCase ID
FIREBOLT_NATIVE_SPEECHSYNTHESIS_01

### TestCase Objective
Verify that the list of voices is returned, is not empty, and that every voice has a name and a language

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt SpeechSynthesis interface | Verify that the interface is created successfully |
| 2 | Get voices | Invoke `voices()` on the SpeechSynthesis interface | Verify that the API call succeeds and returns the list of voices |
| 3 | Log voice count | Log the number of voices returned | Verify that the count is logged |
| 4 | Log voices | Go through each voice and log it as `<name> (<language>)`, with `, default` added inside the brackets for the default voice | Verify that every voice is logged |
| 5 | Check voices are returned | Check the number of voices returned | Verify that at least one voice is returned |
| 6 | Check voices are complete | Go through each voice and check that both its name and its language are not empty | Verify that every voice has a non-empty name and a non-empty language |

---

<a id="speechsynthesis_onvoiceschanged"></a>
### TestCase Name
SpeechSynthesis_onVoicesChanged

### TestCase ID
FIREBOLT_NATIVE_SPEECHSYNTHESIS_02

### TestCase Objective
Verify that a listener for the voices changed event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt SpeechSynthesis interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnVoicesChanged()` with a callback that ignores the event (no event is triggered or verified) | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="speechsynthesis_speak"></a>
### TestCase Name
SpeechSynthesis_speak

### TestCase ID
FIREBOLT_NATIVE_SPEECHSYNTHESIS_03

### TestCase Objective
Verify that a sentence can be spoken and that an utterance ID is returned

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt SpeechSynthesis interface | Verify that the interface is created successfully |
| 2 | Speak text | Invoke `speak()` with the text `Hello from the Firebolt speech synthesis test.` | Verify that the API call succeeds and returns an utterance ID |
| 3 | Log utterance ID | Log the returned utterance ID | Verify that the utterance ID is logged |
| 4 | Cancel speech | Invoke `cancel()` with the utterance ID so the speech does not run into the next test | Verify that the API call succeeds |

---

<a id="speechsynthesis_pause"></a>
### TestCase Name
SpeechSynthesis_pause

### TestCase ID
FIREBOLT_NATIVE_SPEECHSYNTHESIS_04

### TestCase Objective
Verify that an utterance that is being spoken can be paused

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt SpeechSynthesis interface | Verify that the interface is created successfully |
| 2 | Speak text | Invoke `speak()` with a long sentence (`This is a Firebolt speech synthesis test. The sentence is long enough to still be speaking while the test pauses, resumes or cancels it.`) | Verify that the API call succeeds and returns an utterance ID |
| 3 | Log utterance ID | Log the returned utterance ID | Verify that the utterance ID is logged |
| 4 | Pause speech | Invoke `pause()` with the utterance ID | Verify that the API call succeeds |
| 5 | Cancel speech | Invoke `cancel()` with the utterance ID to clean up | Verify that the API call succeeds |

---

<a id="speechsynthesis_resume"></a>
### TestCase Name
SpeechSynthesis_resume

### TestCase ID
FIREBOLT_NATIVE_SPEECHSYNTHESIS_05

### TestCase Objective
Verify that a paused utterance can be resumed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt SpeechSynthesis interface | Verify that the interface is created successfully |
| 2 | Speak text | Invoke `speak()` with the same long sentence used by the pause test | Verify that the API call succeeds and returns an utterance ID |
| 3 | Log utterance ID | Log the returned utterance ID | Verify that the utterance ID is logged |
| 4 | Pause speech | Invoke `pause()` with the utterance ID | Verify that the API call succeeds |
| 5 | Resume speech | Invoke `resume()` with the utterance ID | Verify that the API call succeeds |
| 6 | Cancel speech | Invoke `cancel()` with the utterance ID to clean up | Verify that the API call succeeds |

---

<a id="speechsynthesis_cancel"></a>
### TestCase Name
SpeechSynthesis_cancel

### TestCase ID
FIREBOLT_NATIVE_SPEECHSYNTHESIS_06

### TestCase Objective
Verify that an utterance that is being spoken can be cancelled

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt SpeechSynthesis interface | Verify that the interface is created successfully |
| 2 | Speak text | Invoke `speak()` with the same long sentence used by the pause test | Verify that the API call succeeds and returns an utterance ID |
| 3 | Log utterance ID | Log the returned utterance ID | Verify that the utterance ID is logged |
| 4 | Cancel speech | Invoke `cancel()` with the utterance ID | Verify that the API call succeeds |

---

<a id="speechsynthesis_onutteranceevent"></a>
### TestCase Name
SpeechSynthesis_onUtteranceEvent

### TestCase ID
FIREBOLT_NATIVE_SPEECHSYNTHESIS_07

### TestCase Objective
Verify that a listener for the utterance event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt SpeechSynthesis interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnUtteranceEvent()` with a callback that ignores the event (no event is triggered or verified) | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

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
