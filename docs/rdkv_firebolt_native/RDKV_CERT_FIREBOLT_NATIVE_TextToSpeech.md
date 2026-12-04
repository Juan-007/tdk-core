## TestScript Name
RDKV_CERT_FIREBOLT_NATIVE_TextToSpeech

## Table of Contents

1. [Objective](#objective)
2. [Plugin Pre-conditions](#plugin-pre-conditions)
3. [Test Cases](#test-cases)
   - [TextToSpeech_speak](#texttospeech_speak)
   - [TextToSpeech_pause](#texttospeech_pause)
   - [TextToSpeech_resume](#texttospeech_resume)
   - [TextToSpeech_cancel](#texttospeech_cancel)
   - [TextToSpeech_getspeechstate](#texttospeech_getspeechstate)
   - [TextToSpeech_onWillspeak](#texttospeech_onwillspeak)
   - [TextToSpeech_onSpeechstart](#texttospeech_onspeechstart)
   - [TextToSpeech_onSpeechpause](#texttospeech_onspeechpause)
   - [TextToSpeech_onSpeechresume](#texttospeech_onspeechresume)
   - [TextToSpeech_onSpeechcomplete](#texttospeech_onspeechcomplete)
   - [TextToSpeech_onSpeechinterrupted](#texttospeech_onspeechinterrupted)
   - [TextToSpeech_onNetworkerror](#texttospeech_onnetworkerror)
   - [TextToSpeech_onPlaybackerror](#texttospeech_onplaybackerror)
   - [TextToSpeech_listvoices](#texttospeech_listvoices)
4. [Plugin Post-conditions](#plugin-post-conditions)
5. [Test Attributes](#test-attributes)

## Objective

The `Firebolt::TextToSpeech` interface exposes speaking, pausing, resuming and cancelling speech, reading the speech state and listing voices, along with speech event subscriptions (will speak, start, pause, resume, complete, interrupted, network error and playback error). It is run on-device via the `firebolt-native` GoogleTest binary over a Firebolt WebSocket connection. Each test runs in a worker with a 20 second no-progress timeout; a test that hangs is killed and reported as failed.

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

<a id="texttospeech_speak"></a>
### TestCase Name
TextToSpeech_speak

### TestCase ID
FIREBOLT_NATIVE_TEXTTOSPEECH_01

### TestCase Objective
Verify that a sentence can be spoken and that the response contains a speech ID, a status and a success flag

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt TextToSpeech interface | Verify that the interface is created successfully |
| 2 | Speak text | Invoke `speak()` with a long sentence (`Firebolt live API test. This sentence is intentionally long enough to allow pause, resume, state, and cancel operations.`) | Verify that the API call succeeds and returns the speech response |
| 3 | Log speech ID | Log the returned speech ID | Verify that the speech ID is logged |
| 4 | Log TTS status | Log the returned TTS status | Verify that the TTS status is logged |
| 5 | Check success flag | Check the `success` field of the response | Verify that the success flag is true |
| 6 | Cancel speech | Invoke `cancel()` with the speech ID to clean up | Verify that the API call succeeds |

---

<a id="texttospeech_pause"></a>
### TestCase Name
TextToSpeech_pause

### TestCase ID
FIREBOLT_NATIVE_TEXTTOSPEECH_02

### TestCase Objective
Verify that speech that is being spoken can be paused

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt TextToSpeech interface | Verify that the interface is created successfully |
| 2 | Speak text | Invoke `speak()` with the long sentence used by the speak test | Verify that the API call succeeds and returns a speech ID |
| 3 | Pause speech | Invoke `pause()` with the speech ID | Verify that the API call succeeds and returns the status response |
| 4 | Log TTS status | Log the TTS status from the pause response (only when the call succeeded) | Verify that the TTS status is logged |
| 5 | Check success flag | Check the `success` field of the pause response (only when the call succeeded) | Verify that the success flag is true |
| 6 | Cancel speech | Invoke `cancel()` with the speech ID to clean up | Verify that the API call succeeds |

---

<a id="texttospeech_resume"></a>
### TestCase Name
TextToSpeech_resume

### TestCase ID
FIREBOLT_NATIVE_TEXTTOSPEECH_03

### TestCase Objective
Verify that paused speech can be resumed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt TextToSpeech interface | Verify that the interface is created successfully |
| 2 | Speak text | Invoke `speak()` with the long sentence used by the speak test | Verify that the API call succeeds and returns a speech ID |
| 3 | Pause speech | Invoke `pause()` with the speech ID | Verify that the API call succeeds |
| 4 | Resume speech | Invoke `resume()` with the speech ID | Verify that the API call succeeds and returns the status response |
| 5 | Log TTS status | Log the TTS status from the resume response (only when the call succeeded) | Verify that the TTS status is logged |
| 6 | Check success flag | Check the `success` field of the resume response (only when the call succeeded) | Verify that the success flag is true |
| 7 | Cancel speech | Invoke `cancel()` with the speech ID to clean up | Verify that the API call succeeds |

---

<a id="texttospeech_cancel"></a>
### TestCase Name
TextToSpeech_cancel

### TestCase ID
FIREBOLT_NATIVE_TEXTTOSPEECH_04

### TestCase Objective
Verify that speech that is being spoken can be cancelled

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt TextToSpeech interface | Verify that the interface is created successfully |
| 2 | Speak text | Invoke `speak()` with the long sentence used by the speak test | Verify that the API call succeeds and returns a speech ID |
| 3 | Cancel speech | Invoke `cancel()` with the speech ID | Verify that the API call succeeds and returns the status response |
| 4 | Log TTS status | Log the TTS status from the cancel response | Verify that the TTS status is logged |
| 5 | Check success flag | Check the `success` field of the cancel response | Verify that the success flag is true |

---

<a id="texttospeech_getspeechstate"></a>
### TestCase Name
TextToSpeech_getspeechstate

### TestCase ID
FIREBOLT_NATIVE_TEXTTOSPEECH_05

### TestCase Objective
Verify that the speech state can be read and is one of the accepted states

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt TextToSpeech interface | Verify that the interface is created successfully |
| 2 | Speak text | Invoke `speak()` with the long sentence used by the speak test | Verify that the API call succeeds and returns a speech ID |
| 3 | Get speech state | Invoke `getSpeechState()` with the speech ID | Verify that the API call succeeds and returns the speech state response |
| 4 | Log speech state | Log the returned speech state as a number (only when the call succeeded) | Verify that the speech state is logged |
| 5 | Log TTS status | Log the returned TTS status (only when the call succeeded) | Verify that the TTS status is logged |
| 6 | Check success flag | Check the `success` field of the response (only when the call succeeded) | Verify that the success flag is true |
| 7 | Check state is a recognized value | Check that the speech state is one of `PENDING`, `IN_PROGRESS`, `PAUSED` or `NOT_FOUND` (only when the call succeeded) | Verify that the speech state is one of the accepted states |
| 8 | Cancel speech | Invoke `cancel()` with the speech ID to clean up | Verify that the API call succeeds |

---

<a id="texttospeech_onwillspeak"></a>
### TestCase Name
TextToSpeech_onWillspeak

### TestCase ID
FIREBOLT_NATIVE_TEXTTOSPEECH_06

### TestCase Objective
Verify that a listener for the will speak event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt TextToSpeech interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnWillSpeak()` with a callback that ignores the event (no event is triggered or verified) | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="texttospeech_onspeechstart"></a>
### TestCase Name
TextToSpeech_onSpeechstart

### TestCase ID
FIREBOLT_NATIVE_TEXTTOSPEECH_07

### TestCase Objective
Verify that a listener for the speech start event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt TextToSpeech interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnSpeechStart()` with a callback that ignores the event (no event is triggered or verified) | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="texttospeech_onspeechpause"></a>
### TestCase Name
TextToSpeech_onSpeechpause

### TestCase ID
FIREBOLT_NATIVE_TEXTTOSPEECH_08

### TestCase Objective
Verify that a listener for the speech pause event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt TextToSpeech interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnSpeechPause()` with a callback that ignores the event (no event is triggered or verified) | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="texttospeech_onspeechresume"></a>
### TestCase Name
TextToSpeech_onSpeechresume

### TestCase ID
FIREBOLT_NATIVE_TEXTTOSPEECH_09

### TestCase Objective
Verify that a listener for the speech resume event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt TextToSpeech interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnSpeechResume()` with a callback that ignores the event (no event is triggered or verified) | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="texttospeech_onspeechcomplete"></a>
### TestCase Name
TextToSpeech_onSpeechcomplete

### TestCase ID
FIREBOLT_NATIVE_TEXTTOSPEECH_10

### TestCase Objective
Verify that a listener for the speech complete event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt TextToSpeech interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnSpeechComplete()` with a callback that ignores the event (no event is triggered or verified) | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="texttospeech_onspeechinterrupted"></a>
### TestCase Name
TextToSpeech_onSpeechinterrupted

### TestCase ID
FIREBOLT_NATIVE_TEXTTOSPEECH_11

### TestCase Objective
Verify that a listener for the speech interrupted event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt TextToSpeech interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnSpeechInterrupted()` with a callback that ignores the event (no event is triggered or verified) | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="texttospeech_onnetworkerror"></a>
### TestCase Name
TextToSpeech_onNetworkerror

### TestCase ID
FIREBOLT_NATIVE_TEXTTOSPEECH_12

### TestCase Objective
Verify that a listener for the network error event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt TextToSpeech interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnNetworkError()` with a callback that ignores the event (no event is triggered or verified) | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="texttospeech_onplaybackerror"></a>
### TestCase Name
TextToSpeech_onPlaybackerror

### TestCase ID
FIREBOLT_NATIVE_TEXTTOSPEECH_13

### TestCase Objective
Verify that a listener for the playback error event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt TextToSpeech interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnPlaybackError()` with a callback that ignores the event (no event is triggered or verified) | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="texttospeech_listvoices"></a>
### TestCase Name
TextToSpeech_listvoices

### TestCase ID
FIREBOLT_NATIVE_TEXTTOSPEECH_14

### TestCase Objective
Verify that the list of voices for `en-US` can be read

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt TextToSpeech interface | Verify that the interface is created successfully |
| 2 | List voices | Invoke `listVoices()` with the language `en-US` | Verify that the API call succeeds and returns the voices response |
| 3 | Log TTS status | Log the returned TTS status | Verify that the TTS status is logged |
| 4 | Log voice count | Log the number of voices returned (the count itself is not checked) | Verify that the count is logged |
| 5 | Log voices | Go through each returned voice and log it as `voice-<n>` | Verify that every voice is logged |

## Plugin Post-conditions

### Plugin Post-condition 1: Disconnect_From_Firebolt

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Disconnect | Disconnect from the Firebolt endpoint | Verify that the disconnect from the Firebolt endpoint succeeds |

## Test Attributes

**Supported Models** : Video_Accelerator, RPI-Client

**Estimated duration** : 6 mins

**Priority** : High

**Release Version** : M155

<div align="right"><a href="#testscript-name">Go to Top</a></div>
