## TestCase ID
RDKV_MEDIA_1197
## TestCase Name
RDKV_CERT_MVS_Video_HTML_AAMP_PlayPause_DASH_H264_Main
<a name="head.TOC"></a>
## Table Of Contents
- [Objective](#head.Objective)
- [Precondition](#head.Precondition)
- [Test Steps](#head.TestSteps)
- [Test Attributes](#head.Attributes)

<a name="head.Objective"></a>
## Objective
To launch an HTML video player application via AppManager and perform pause and play of a H.264 DASH (Main profile) stream using the HTML-integrated native AAMP player, validating the expected media events and player behaviour. The test confirms that the video pauses correctly, with the video position remaining stationary during the pause interval, and that playback resumes normally with the video position advancing at the expected rate after resume.

<a name="head.Precondition"></a>
## Preconditions
|#| Step Name | Step Description | Expected Result |
|-|---------|-----------------|----------------|
| 1 | Verify that the WPEFramework process is running on the device. | Verify that the WPEFramework process is active and running on the device. | WPEFramework should be active and running on the device. |
| 2 | Verify that the BOLT package host path is configured correctly. | Verify that BOLT package host path is configured. MediaValidationVariables.bolt_packages_base_path must be set to the BOLT packages | Ensure that the BOLT package host path is configured and accessible. |
| 3 | Verify that the BOLT app download URL resolves correctly. | Verify that BOLT app download URL resolves correctly. MediaValidationVariables.html_player_app_download_url is derived from the base path and must resolve to the BOLT app package URL. | Ensure that the BOLT app package URL is valid and accessible for download. |
| 4 | Verify that the native AAMP player is accessible on the device. | Verify that the image contains the native AAMP player and that it is accessible for playback. | Ensure that the native AAMP player is present and accessible on the device. |
| 5 | Verify that pause interval is configured. | Verify that pause interval is configured. MediaValidationVariables.pause_interval must be set to the pause interval value (in seconds). | Ensure that MediaValidationVariables.pause_interval is configured with the required value. |
| 6 | Verify that play interval is configured. | Verify that play interval is configured. MediaValidationVariables.play_interval must be set to the play interval value (in seconds). | Ensure that MediaValidationVariables.play_interval is configured with the required value. |
| 7 | Verify that the H.264 DASH (Main profile) stream variable (video_src_url_dash_h264_main) is configured in MediaValidationVariables.py and points to "/DASH_H264_AAC_Main/dash_h264_avc_aac_fmp4_main.mpd", resolving to a valid and accessible stream location. | Verify that the H.264 DASH (Main profile) stream variable (video_src_url_dash_h264_main) is configured in MediaValidationVariables.py and points to "/DASH_H264_AAC_Main/dash_h264_avc_aac_fmp4_main.mpd", resolving to a valid and accessible stream location. | Ensure that MediaValidationVariables.py is configured with the required value. |
| 8 | Check whether the app is already installed on the device. | Query the installed package list using the following request: <br><code>{"jsonrpc": "2.0", "id": 1234567890, "method": "org.rdk.AppPackageManager.1.listPackages"}</code>. | Verify that the app is installed on the device. |
| 9 | Download the app package when it is not already available. | If the app is not installed, then download the package using the following request: <br><code>{"jsonrpc": "2.0", "id": 1234567890, "method": "org.rdk.DownloadManager.1.download", "params": {"url": "<app_download_url>"}}</code>. | Ensure that the app package is downloaded successfully. |
| 10 | Install the downloaded app package through PackageManager. | Install the package using the following request: <br><code>{"jsonrpc": "2.0", "id": 1234567890, "method": "org.rdk.AppPackageManager.install", "params": {"packageId": "com.rdkcentral.html-player", "version": "0.1.0", "additionalMetadata": [{"name": "type", "value": "native/dac-app"}], "fileLocator": "<PACKAGEMANAGER_FILE_LOCATOR>/package<download_id>"}}</code>. | Confirm that the app package is installed successfully on the device. |

<a name="head.TestSteps"></a>
## Test Steps

|#| Step Name | Step Description | Expected Result |
|-|---------|-----------------|----------------|
| 1 | Set playback operations for given stream. | Configure the pause(30),play(10) operations for stream: The AAMP native player will play the stream for 30 seconds and then pause the video, then keep paused for 10 seconds and then resume playback. | Ensure that the playback operations are set as specified for given stream. |
| 2 | Fetch the AAMP native player application instance ID. | Retrieve the app instance ID for the AAMP native player from the loaded apps response. This instance ID will be used as the instanceid parameter when constructing the launch URL for AppManager. | Ensure that a valid AAMP native player instance ID is successfully retrieved. |
| 3 | Store the launch URL in PersistentStore. | Construct and store the launch URL in PersistentStore for AppManager launch, ensuring the AAMP player instance ID is passed as a URL parameter. <br>Sample URL: `http://<TM_IP>:<port>/tdkservice/fileStore/lightning-apps/htmlplayer.html?player=aamp&url=<video_src_url_dash_h264_main>&operations=pause(30),play(10)&instanceid=<aamp-instance-id>` | Ensure that launch URL is successfully stored in PersistentStore. |
| 4 | Launch the app through AppManager | Launch the test app through AppManager using the URL stored in PersistentStore using the following request: <br><code>{"jsonrpc":"2.0", "id":1, "method":"org.rdk.AppManager.1.launchApp", "params":{"appId": "com.rdkcentral.html-player"}}</code>. | Ensure that the app launches successfully via AppManager. |
| 5 | Check loaded apps and verify app presence. | Check whether the app is listed in loaded apps using the following request: <br><code>{"jsonrpc": "2.0", "id": 1234567890, "method": "org.rdk.AppManager.getLoadedApps"}</code>. | Verify that com.rdkcentral.html-player is present in the loaded apps list. |
| 6 | Connect to the AAMP native player and register for events. | The HTML player connects to the AAMP native player over a WebSocket connection, opens a playback session using the native player app's instance ID, configures the session, and registers for playback events. | Ensure that the WebSocket connection to the AAMP native player is established and the playback session is opened successfully. |
| 7 | Execute play and pause operations and capture media events. | After initial playback, the player pauses the video. A paused event confirms the video has stopped. During the pause interval, the video position is monitored to confirm it does not advance. The player then resumes playback, and a play event confirms the video has resumed. The video position is confirmed to advance again at the normal rate after resumption. | Ensure that the play and pause events are captured for the configured operations. |
| 8 | Validate the captured media playback events and update the test result. | If the video pauses successfully with no position advancement during the pause interval, and then resumes playing with the position advancing at the normal rate, the application reports SUCCESS; otherwise, it reports FAILURE. The test result is updated as SUCCESS or FAILURE based on playback event validation and process check status. | Ensure that the test result is updated as SUCCESS or FAILURE based on the play and pause event validation and proc check status. |
| 9 | Close the AAMP native player session and WebSocket. | Close the playback session with the AAMP native player, then close the WebSocket connection. | Ensure that the AAMP native player session is closed successfully and the WebSocket connection is terminated. |
| 10 | Terminate the app and restore test environment. | Terminate the test app through AppManager using the following request: <br><code>{"jsonrpc":"2.0", "id":1, "method":"org.rdk.AppManager.1.terminateApp", "params":{"appId": "com.rdkcentral.html-player"}}</code> and restore the test environment. | Ensure that the app is terminated and the test environment is restored. |

<a name="head.Attributes"></a>
## Test Attributes

**Supported Models**: RPI-Client, Video_Accelerator

**Estimated duration**: 5 mins

**Priority**: High

**Release Version**: M155<div align="right"><sup>[Go To Top](#head.TOC)</sup></div>