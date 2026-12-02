## TestCase ID
RDKV_MEDIA_1189
## TestCase Name
RDKV_CERT_MVS_Video_HTML_AAMP_Play_DASH_AAC_EC3
<a name="head.TOC"></a>
## Table Of Contents
- [Objective](#head.Objective)
- [Precondition](#head.Precondition)
- [Test Steps](#head.TestSteps)
- [Test Attributes](#head.Attributes)

<a name="head.Objective"></a>
## Objective
To launch an HTML video player application via AppManager and play a H.264 DASH AAC stream for a configured interval, then switch to a secondary H.264 DASH EC3 stream using the HTML-integrated native AAMP player, and close the player. The test verifies that the primary stream opens successfully, the URL change to the secondary stream completes without errors, and the video progresses continuously without stalls or interruptions throughout both stages before the player closes.

<a name="head.Precondition"></a>
## Preconditions
|#| Step Name | Step Description | Expected Result |
|-|---------|-----------------|----------------|
| 1 | Verify that the WPEFramework process is running on the device. | Verify that the WPEFramework process is active and running on the device. | WPEFramework should be active and running on the device. |
| 2 | Verify that the BOLT package host path is configured correctly. | Verify that BOLT package host path is configured. MediaValidationVariables.bolt_packages_base_path must be set to the BOLT packages | Ensure that the BOLT package host path is configured and accessible. |
| 3 | Verify that the BOLT app download URL resolves correctly. | Verify that BOLT app download URL resolves correctly. MediaValidationVariables.html_player_app_download_url is derived from the base path and must resolve to the BOLT app package URL. | Ensure that the BOLT app package URL is valid and accessible for download. |
| 4 | Verify that the native AAMP player is accessible on the device. | Verify that the image contains the native AAMP player and that it is accessible for playback. | Ensure that the native AAMP player is present and accessible on the device. |
| 5 | Verify that close interval is configured. | Verify that close interval is configured. MediaValidationVariables.close_interval must be set to the close interval value (in seconds). | Ensure that MediaValidationVariables.close_interval is configured with the required value. |
| 6 | Verify that the primary H.264 DASH AAC stream variable (video_src_url_aac) is configured in MediaValidationVariables.py and points to "/CMAF_Streams/CMAF_H264_AAC/manifest.mpd", resolving to a valid and accessible stream location. | Verify that the primary H.264 DASH AAC stream variable (video_src_url_aac) is configured in MediaValidationVariables.py and points to "/CMAF_Streams/CMAF_H264_AAC/manifest.mpd", resolving to a valid and accessible stream location. | Ensure that MediaValidationVariables.py is configured with the required value. |
| 7 | Verify that the secondary H.264 DASH EC3 stream variable (video_src_url_ec3) is configured in MediaValidationVariables.py and points to "/CMAF_Streams/CMAF_H264_EC3/manifest.mpd", resolving to a valid and accessible stream location. | Verify that the secondary H.264 DASH EC3 stream variable (video_src_url_ec3) is configured in MediaValidationVariables.py and points to "/CMAF_Streams/CMAF_H264_EC3/manifest.mpd", resolving to a valid and accessible stream location. | Ensure that MediaValidationVariables.py is configured with the required value. |
| 8 | Check whether the app is already installed on the device. | Query the installed package list using the following request: <br><code>{"jsonrpc": "2.0", "id": 1234567890, "method": "org.rdk.AppPackageManager.1.listPackages"}</code>. | Verify that the app is installed on the device. |
| 9 | Download the app package when it is not already available. | If the app is not installed, then download the package using the following request: <br><code>{"jsonrpc": "2.0", "id": 1234567890, "method": "org.rdk.DownloadManager.1.download", "params": {"url": "<app_download_url>"}}</code>. | Ensure that the app package is downloaded successfully. |
| 10 | Install the downloaded app package through PackageManager. | Install the package using the following request: <br><code>{"jsonrpc": "2.0", "id": 1234567890, "method": "org.rdk.AppPackageManager.install", "params": {"packageId": "com.rdkcentral.html-player", "version": "0.1.0", "additionalMetadata": [{"name": "type", "value": "native/dac-app"}], "fileLocator": "<PACKAGEMANAGER_FILE_LOCATOR>/package<download_id>"}}</code>. | Confirm that the app package is installed successfully on the device. |

<a name="head.TestSteps"></a>
## Test Steps

|#| Step Name | Step Description | Expected Result |
|-|---------|-----------------|----------------|
| 1 | Set playback operations for given stream. | Configure the changeurl(60),close(60) operations for stream: The AAMP native player will play the primary H.264 DASH AAC stream for 60 seconds, then switch to the secondary H.264 DASH EC3 stream via changeurl, play for 60 seconds, and then close the player. | Ensure that the playback operations are set as specified for given stream. |
| 2 | Fetch the AAMP native player application instance ID. | Retrieve the app instance ID for the AAMP native player from the loaded apps response. This instance ID will be used as the instanceid parameter when constructing the launch URL for AppManager. | Ensure that a valid AAMP native player instance ID is successfully retrieved. |
| 3 | Store the launch URL in PersistentStore. | Construct and store the launch URL in PersistentStore for AppManager launch, ensuring the AAMP player instance ID is passed as a URL parameter. <br>Sample URL: `http://<TM_IP>:<port>/tdkservice/fileStore/lightning-apps/htmlplayer.html?player=aamp&url=<video_src_url_aac>&operations=changeurl(60),close(60)&options=checkInterval(10),secondaryURL(<video_src_url_ec3>)&instanceid=<aamp-instance-id>` | Ensure that launch URL is successfully stored in PersistentStore. |
| 4 | Launch the app through AppManager | Launch the test app through AppManager using the URL stored in PersistentStore using the following request: <br><code>{"jsonrpc":"2.0", "id":1, "method":"org.rdk.AppManager.1.launchApp", "params":{"appId": "com.rdkcentral.html-player"}}</code>. | Ensure that the app launches successfully via AppManager. |
| 5 | Check loaded apps and verify app presence. | Check whether the app is listed in loaded apps using the following request: <br><code>{"jsonrpc": "2.0", "id": 1234567890, "method": "org.rdk.AppManager.getLoadedApps"}</code>. | Verify that com.rdkcentral.html-player is present in the loaded apps list. |
| 6 | Connect to the AAMP native player and register for events. | The HTML player connects to the AAMP native player over a WebSocket connection, opens a playback session using the native player app's instance ID, configures the session, and registers for playback events. | Ensure that the WebSocket connection to the AAMP native player is established and the playback session is opened successfully. |
| 7 | Run primary and secondary stream playback and capture media events. | The player opens the primary H.264 DASH AAC stream and starts playback successfully. A play event confirms that playback has begun. After the configured interval, the player switches to the secondary H.264 DASH EC3 stream URL; a play event confirms playback resumes on the secondary stream, and the video position is tracked across both stages to ensure continuous progression without stalls. The player closes automatically after the configured duration. | Ensure that playback events are captured for both the primary and secondary stream stages. |
| 8 | Validate the captured media playback events and update the test result. | If the primary stream plays successfully, the URL change to the secondary stream completes without errors, and the video position advances continuously without stalls or interruptions across both stages, the application reports SUCCESS; otherwise, it reports FAILURE. The test result is updated as SUCCESS or FAILURE based on playback event validation and process check status. | Ensure that the test result is updated as SUCCESS or FAILURE based on the playback event validation and proc check status. |
| 9 | Close the AAMP native player session and WebSocket. | Close the playback session with the AAMP native player, then close the WebSocket connection. | Ensure that the AAMP native player session is closed successfully and the WebSocket connection is terminated. |
| 10 | Terminate the app and restore test environment. | Terminate the test app through AppManager using the following request: <br><code>{"jsonrpc":"2.0", "id":1, "method":"org.rdk.AppManager.1.terminateApp", "params":{"appId": "com.rdkcentral.html-player"}}</code> and restore the test environment. | Ensure that the app is terminated and the test environment is restored. |

<a name="head.Attributes"></a>
## Test Attributes

**Supported Models**: RPI-Client, Video_Accelerator

**Estimated duration**: 5 mins

**Priority**: High

**Release Version**: M155<div align="right"><sup>[Go To Top](#head.TOC)</sup></div>