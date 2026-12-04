/*
 If not stated otherwise in this file or this component's Licenses.txt file the
 following copyright and licenses apply:

 Copyright 2026 RDK Management

 Licensed under the Apache License, Version 2.0 (the "License");
 you may not use this file except in compliance with the License.
	 You may obtain a copy of the License at

 http://www.apache.org/licenses/LICENSE-2.0

 Unless required by applicable law or agreed to in writing, software
 distributed under the License is distributed on an "AS IS" BASIS,
	 WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
	 See the License for the specific language governing permissions and
 limitations under the License.
*/

// Generic thunder websocket connection settings for fetching url
var WEBSOCKET_URL = 'ws://127.0.0.1:9998/jsonrpc';
var WEBSOCKET_TIMEOUT = 10000;

// HTML5 video FPS / dropped-frame validation thresholds
var DEFAULT_EXPECTED_FPS = 30;
var FPS_THRESHOLD = 3;
var DROPPED_FRAMES_THRESHOLD = 5000;

// AAMP native player (org.rdk.nativeplayer) thunder websocket variables
var AAMP_NATIVEPLAYER_WS_HOST = 'ws://127.0.0.1';
var AAMP_NATIVEPLAYER_WS_PORT = 10101;
var AAMP_WS_CONNECT_RETRIES = 30;
var AAMP_OPEN_SESSION_RETRIES = 3;