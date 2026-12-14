;;;; hid.lisp - the IPC declarations of hid's interfaces that have no body here yet.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Imported once from the user's all_ipc.json ([ALLIPC]) and Switch-Ghidra-Guides' IPC dumps
;;;; ([SWGHIDRA]); edited here from then on (README.md in this folder).

(in-package :os.horizon.service)

(defipc-interface "nn::hid::IHidDebugServer" :services ("hid:dbg") :fallback "stub_ok")
(defipc-interface "nn::hid::IHidTemporaryServer" :services ("hid:tmp") :fallback "stub_ok")

(defipc-command "nn::hid::IHidDebugServer" 51 "SetXpadAutoPilotState"
  :unserved t :nosig t :firmware "1.0.0-9.2.0")

(defipc-command "nn::hid::IHidDebugServer" 52 "UnsetXpadAutoPilotState"
  :unserved t :nosig t :firmware "1.0.0-9.2.0")

(defipc-command "nn::hid::IHidDebugServer" 53 "DeactivateJoyXpad"
  :unserved t :nosig t :firmware "1.0.0-9.2.0")

(defipc-command "nn::hid::IHidDebugServer" 123 "DeactivateInputDetector"
  :unserved t :nosig t :firmware "1.0.0-9.2.0")

(defipc-command "nn::hid::IHidDebugServer" 301 "GetAbstractedPadHandles"
  :unserved t :nosig t :firmware "5.0.0-8.1.0")

(defipc-command "nn::hid::IHidDebugServer" 302 "GetAbstractedPadState"
  :unserved t :nosig t :firmware "5.0.0-8.1.0")

(defipc-command "nn::hid::IHidDebugServer" 303 "GetAbstractedPadsState"
  :unserved t :nosig t :firmware "5.0.0-8.1.0")

(defipc-command "nn::hid::IHidDebugServer" 321 "SetAutoPilotVirtualPadState"
  :unserved t :nosig t :firmware "5.0.0-8.1.0")

(defipc-command "nn::hid::IHidDebugServer" 322 "UnsetAutoPilotVirtualPadState"
  :unserved t :nosig t :firmware "5.0.0-8.1.0")

(defipc-command "nn::hid::IHidDebugServer" 351 "GetRegisteredDevicesCountDebug"
  :unserved t :nosig t :firmware "17.0.0-18.1.0")

(defipc-command "nn::hid::IHidDebugServer" 352 "DeleteRegisteredDevicesDebug"
  :unserved t :nosig t :firmware "17.0.0-18.1.0")

(defipc-command "nn::hid::IHidServer" 408 "GetNpadOfHighestBatteryLevelForJoyRight"
  :unserved t :nosig t :firmware "9.0.0-9.2.0")

(defipc-command "nn::hid::IHidSystemServer" 171 "Cmd171"
  :args ((pid pid))
  :out-handles ((out-handle0 copy))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 181 "Cmd181"
  :args ((pid pid))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 214 "GetXcdHandleForNpadWithNfc"
  :unserved t :nosig t :firmware "4.0.0-18.1.0")

(defipc-command "nn::hid::IHidSystemServer" 251 "Cmd251"
  :args ((in-raw (bytes #x8 8)))
  :buffers ((buf0 #x31))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 252 "Cmd252"
  :args ((in-raw (bytes #x8 8)))
  :buffers ((buf0 #x31))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 253 "Cmd253"
  :args ((in-raw (bytes #x8 8)))
  :buffers ((buf0 #x31))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 543 "GetRegisteredDevicesOld"
  :unserved t :nosig t :firmware "GetRegisteredDevices 1.0.0-4.1.0; GetRegisteredDevicesOld 5.0.0-18.1.0")

(defipc-command "nn::hid::IHidSystemServer" 550 "Cmd550"
  :outs ((out-raw (bytes #xC 4)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 704 "Cmd704"
  :buffers ((buf0 #xA))
  :outs ((out-raw (bytes #x8 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 705 "Cmd705"
  :args ((in-raw (bytes #x8 8)))
  :buffers ((buf0 #xA))
  :outs ((out-raw (bytes #x8 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 707 "Cmd707"
  :args ((in-raw (bytes #x8 8)))
  :outs ((out-raw (bytes #x1 1)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 721 "Cmd721"
  :buffers ((buf0 #x22))
  :outs ((out-raw (bytes #x8 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 722 "Cmd722"
  :args ((in-raw (bytes #x18 8)))
  :outs ((out-raw (bytes #x8 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 723 "Cmd723"
  :args ((in-raw (bytes #x10 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 724 "Cmd724"
  :args ((pid pid) (in-raw (bytes #x8 8)))
  :outs ((out-raw (bytes #x8 8)))
  :out-handles ((out-handle0 copy))
  :unserved t :unsorted t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 725 "Cmd725"
  :args ((pid pid) (in-raw (bytes #x8 8)))
  :outs ((out-raw (bytes #x8 8)))
  :out-handles ((out-handle0 copy))
  :unserved t :unsorted t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 726 "Cmd726"
  :args ((in-raw (bytes #x18 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 727 "Cmd727"
  :args ((in-raw (bytes #x8 8)))
  :outs ((out-raw (bytes #x10 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 728 "Cmd728"
  :args ((in-raw (bytes #x8 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 729 "Cmd729"
  :args ((in-raw (bytes #x8 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 730 "Cmd730"
  :args ((in-raw (bytes #x8 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 731 "Cmd731"
  :args ((in-raw (bytes #x8 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 732 "Cmd732"
  :args ((pid pid) (in-raw (bytes #x8 8)))
  :outs ((out-raw (bytes #x8 8)))
  :out-handles ((out-handle0 copy))
  :unserved t :unsorted t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 733 "Cmd733"
  :args ((in-raw (bytes #x8 8)))
  :outs ((out-raw (bytes #x8 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 734 "Cmd734"
  :args ((in-raw (bytes #x10 8)))
  :outs ((out-raw (bytes #x10 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 735 "Cmd735"
  :args ((in-raw (bytes #x8 8)))
  :outs ((out-raw (bytes #x8 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 736 "Cmd736"
  :args ((in-raw (bytes #x8 8)))
  :outs ((out-raw (bytes #x8 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 737 "Cmd737"
  :args ((pid pid) (in-raw (bytes #x8 8)))
  :handles ((handle0 copy))
  :unserved t :unsorted t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 738 "Cmd738"
  :args ((pid pid) (in-raw (bytes #x8 8)))
  :handles ((handle0 copy))
  :unserved t :unsorted t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 739 "Cmd739"
  :args ((pid pid) (in-raw (bytes #x8 8)))
  :outs ((out-raw (bytes #x8 8)))
  :out-handles ((out-handle0 copy))
  :unserved t :unsorted t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 740 "Cmd740"
  :args ((in-raw (bytes #x8 8)))
  :outs ((out-raw (bytes #x8 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 741 "Cmd741"
  :args ((in-raw (bytes #x8 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 742 "Cmd742"
  :outs ((out-raw (bytes #x1 1)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 743 "Cmd743"
  :args ((in-raw (bytes #x10 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 744 "Cmd744"
  :args ((pid pid) (in-raw (bytes #x8 8)))
  :outs ((out-raw (bytes #x8 8)))
  :out-handles ((out-handle0 copy))
  :unserved t :unsorted t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 745 "Cmd745"
  :args ((in-raw (bytes #x8 8)))
  :outs ((out-raw (bytes #x8 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 746 "Cmd746"
  :args ((in-raw (bytes #x8 8)))
  :outs ((out-raw (bytes #x2 2)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 900 "ActivateInputDetector"
  :unserved t :nosig t :firmware "1.0.0-9.2.0")

(defipc-command "nn::hid::IHidSystemServer" 901 "NotifyInputDetector"
  :unserved t :nosig t :firmware "1.0.0-9.2.0")

(defipc-command "nn::hid::IHidSystemServer" 1130 "InitializeUsbFirmwareUpdate"
  :unserved t :nosig t :firmware "6.0.0-15.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1200 "IsButtonConfigSupported"
  :unserved t :nosig t :firmware "10.0.0-17.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1201 "IsButtonConfigEmbeddedSupported"
  :unserved t :nosig t :firmware "DeleteButtonConfig 10.0.0-10.2.0; IsButtonConfigEmbeddedSupported 11.0.0-17.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1202 "DeleteButtonConfig"
  :unserved t :nosig t :firmware "SetButtonConfigEnabled 10.0.0-10.2.0; DeleteButtonConfig 11.0.0-17.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1203 "DeleteButtonConfigEmbedded"
  :unserved t :nosig t :firmware "IsButtonConfigEnabled 10.0.0-10.2.0; DeleteButtonConfigEmbedded 11.0.0-17.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1204 "SetButtonConfigEnabled"
  :unserved t :nosig t :firmware "SetButtonConfigEmbedded 10.0.0-10.2.0; SetButtonConfigEnabled 11.0.0-17.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1205 "SetButtonConfigEmbeddedEnabled"
  :unserved t :nosig t :firmware "SetButtonConfigFull 10.0.0-10.2.0; SetButtonConfigEmbeddedEnabled 11.0.0-17.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1206 "IsButtonConfigEnabled"
  :unserved t :nosig t :firmware "SetButtonConfigLeft 10.0.0-10.2.0; IsButtonConfigEnabled 11.0.0-17.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1207 "IsButtonConfigEmbeddedEnabled"
  :unserved t :nosig t :firmware "SetButtonConfigRight 10.0.0-10.2.0; IsButtonConfigEmbeddedEnabled 11.0.0-17.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1208 "SetButtonConfigEmbedded"
  :unserved t :nosig t :firmware "GetButtonConfigEmbedded 10.0.0-10.2.0; SetButtonConfigEmbedded 11.0.0-17.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1209 "SetButtonConfigFull"
  :unserved t :nosig t :firmware "GetButtonConfigFull 10.0.0-10.2.0; SetButtonConfigFull 11.0.0-17.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1210 "GetButtonConfigLeft"
  :unserved t :nosig t :firmware "10.0.0-10.2.0")

(defipc-command "nn::hid::IHidSystemServer" 1211 "SetButtonConfigRight"
  :unserved t :nosig t :firmware "GetButtonConfigRight 10.0.0-10.2.0; SetButtonConfigRight 11.0.0-17.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1212 "GetButtonConfigEmbedded"
  :unserved t :nosig t :firmware "11.0.0-17.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1213 "GetButtonConfigFull"
  :unserved t :nosig t :firmware "11.0.0-17.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1214 "GetButtonConfigLeft_1214"
  :unserved t :nosig t :firmware "11.0.0-17.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1215 "GetButtonConfigRight"
  :unserved t :nosig t :firmware "11.0.0-17.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1259 "GetButtonConfigStorageEmbeddedDeprecated"
  :unserved t :nosig t :firmware "GetButtonConfigStorageEmbeddedDeprecated 10.0.0-10.2.0; GetButtonConfigStorageEmbeddedDeprecated 11.0.0-12.1.0")

(defipc-command "nn::hid::IHidSystemServer" 1260 "GetButtonConfigStorageFullDeprecated"
  :unserved t :nosig t :firmware "GetButtonConfigStorageFullDeprecated 10.0.0-10.2.0; GetButtonConfigStorageFullDeprecated 11.0.0-12.1.0")

(defipc-command "nn::hid::IHidSystemServer" 1261 "GetButtonConfigStorageLeftDeprecated"
  :unserved t :nosig t :firmware "GetButtonConfigStorageLeftDeprecated 10.0.0-10.2.0; GetButtonConfigStorageLeftDeprecated 11.0.0-12.1.0")

(defipc-command "nn::hid::IHidSystemServer" 1262 "GetButtonConfigStorageRightDeprecated"
  :unserved t :nosig t :firmware "GetButtonConfigStorageRightDeprecated 10.0.0-10.2.0; GetButtonConfigStorageRightDeprecated 11.0.0-12.1.0")

(defipc-command "nn::hid::IHidSystemServer" 1263 "SetButtonConfigStorageEmbeddedDeprecated"
  :unserved t :nosig t :firmware "SetButtonConfigStorageEmbeddedDeprecated 10.0.0-10.2.0; SetButtonConfigStorageEmbeddedDeprecated 11.0.0-12.1.0")

(defipc-command "nn::hid::IHidSystemServer" 1264 "SetButtonConfigStorageFullDeprecated"
  :unserved t :nosig t :firmware "SetButtonConfigStorageFullDeprecated 10.0.0-10.2.0; SetButtonConfigStorageFullDeprecated 11.0.0-12.1.0")

(defipc-command "nn::hid::IHidSystemServer" 1265 "SetButtonConfigStorageLeftDeprecated"
  :unserved t :nosig t :firmware "SetButtonConfigStorageLeftDeprecated 10.0.0-10.2.0; SetButtonConfigStorageLeftDeprecated 11.0.0-12.1.0")

(defipc-command "nn::hid::IHidSystemServer" 1266 "SetButtonConfigStorageRightDeprecated"
  :unserved t :nosig t :firmware "SetButtonConfigStorageRightDeprecated 10.0.0-10.2.0; SetButtonConfigStorageRightDeprecated 11.0.0-12.1.0")

(defipc-command "nn::hid::IHidSystemServer" 1292 "Cmd1292"
  :args ((in-raw (bytes #x8 8)))
  :outs ((out-raw (bytes #x1 1)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1293 "Cmd1293"
  :unserved t :nosig t :firmware "0.0.0+ ounceOnly")

(defipc-command "nn::hid::IHidSystemServer" 1294 "Cmd1294"
  :unserved t :nosig t :firmware "0.0.0+ ounceOnly")

(defipc-command "nn::hid::IHidSystemServer" 1295 "Cmd1295"
  :unserved t :nosig t :firmware "0.0.0+ ounceOnly")

(defipc-command "nn::hid::IHidSystemServer" 1296 "Cmd1296"
  :unserved t :nosig t :firmware "0.0.0+ ounceOnly")

(defipc-command "nn::hid::IHidSystemServer" 1297 "Cmd1297"
  :buffers ((buf0 #x15))
  :outs ((out-raw (bytes #x1 1)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1298 "Cmd1298"
  :args ((in-raw (bytes #x4 4)))
  :outs ((out-raw (bytes #x1 1)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1299 "Cmd1299"
  :args ((in-raw (bytes #x4 4)))
  :buffers ((buf0 #x16) (buf1 #x1A))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1300 "Cmd1300"
  :args ((in-raw (bytes #x4 4)))
  :buffers ((buf0 #x15) (buf1 #x19))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1301 "Cmd1301"
  :args ((in-raw (bytes #x4 4)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1302 "Cmd1302"
  :args ((in-raw (bytes #x8 8)))
  :buffers ((buf0 #x15))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1303 "Cmd1303"
  :args ((in-raw (bytes #x8 8)))
  :buffers ((buf0 #x16))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1304 "Cmd1304"
  :args ((in-raw (bytes #x4 4)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1305 "Cmd1305"
  :args ((in-raw (bytes #xC 4)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1306 "Cmd1306"
  :args ((in-raw (bytes #x4 4)))
  :outs ((out-raw (bytes #x8 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1307 "Cmd1307"
  :args ((in-raw (bytes #x4 4)))
  :outs ((out-raw (bytes #x1 1)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1310 "Cmd1310"
  :args ((in-raw (bytes #x1 1)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1350 "Cmd1350"
  :out-handles ((out-handle0 copy))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1351 "Cmd1351"
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1352 "Cmd1352"
  :outs ((out-raw (bytes #x1 1)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1360 "Cmd1360"
  :out-handles ((out-handle0 copy))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1361 "Cmd1361"
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1362 "Cmd1362"
  :buffers ((buf0 #x16))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1380 "Cmd1380"
  :args ((pid pid))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1381 "Cmd1381"
  :args ((pid pid))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1382 "Cmd1382"
  :args ((pid pid))
  :outs ((out-raw (bytes #x1 1)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1383 "Cmd1383"
  :args ((pid pid))
  :outs ((out-raw (bytes #x4 4)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1384 "Cmd1384"
  :args ((pid pid))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1385 "Cmd1385"
  :args ((pid pid))
  :out-handles ((out-handle0 copy))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1386 "Cmd1386"
  :args ((pid pid) (in-raw (bytes #x8 8)))
  :unserved t :unsorted t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1387 "Cmd1387"
  :args ((pid pid))
  :outs ((out-raw (bytes #x1 1)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1388 "Cmd1388"
  :args ((pid pid))
  :outs ((out-raw (bytes #x4 4)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1400 "Cmd1400"
  :args ((pid pid) (in-raw (bytes #x8 8)))
  :outs ((out-raw (bytes #x1 1)))
  :unserved t :unsorted t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1401 "Cmd1401"
  :args ((pid pid) (in-raw (bytes #x8 8)))
  :unserved t :unsorted t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1445 "Cmd1445"
  :args ((pid pid) (in-raw (bytes #x10 8)))
  :handles ((handle0 copy))
  :unserved t :unsorted t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1446 "Cmd1446"
  :args ((pid pid))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1447 "Cmd1447"
  :args ((pid pid) (in-raw (bytes #x8 8)))
  :unserved t :unsorted t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1448 "Cmd1448"
  :args ((in-raw (bytes #x10 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1449 "Cmd1449"
  :args ((pid pid) (in-raw (bytes #x18 8)))
  :handles ((handle0 copy))
  :unserved t :unsorted t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1455 "Cmd1455"
  :args ((pid pid) (in-raw (bytes #x8 8)))
  :unserved t :unsorted t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1456 "Cmd1456"
  :args ((pid pid))
  :outs ((out-raw (bytes #x4 4)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1457 "Cmd1457"
  :args ((pid pid) (in-raw (bytes #x8 8)))
  :unserved t :unsorted t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1458 "Cmd1458"
  :args ((pid pid))
  :outs ((out-raw (bytes #x1 1)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1459 "Cmd1459"
  :args ((pid pid))
  :buffers ((buf0 #x9))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1460 "Cmd1460"
  :args ((pid pid))
  :buffers ((buf0 #xA))
  :outs ((out-raw (bytes #x8 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1461 "Cmd1461"
  :args ((pid pid) (in-raw (bytes #x8 8)))
  :unserved t :unsorted t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1470 "Cmd1470"
  :args ((pid pid) (in-raw (bytes #x8 8)))
  :unserved t :unsorted t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1471 "Cmd1471"
  :args ((pid pid))
  :outs ((out-raw (bytes #x1 1)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1472 "Cmd1472"
  :args ((in-raw (bytes #x10 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1473 "Cmd1473"
  :args ((in-raw (bytes #x8 8)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1474 "Cmd1474"
  :args ((in-raw (bytes #x1 1)))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 1480 "Cmd1480"
  :args ((pid pid))
  :out-handles ((out-handle0 copy))
  :unserved t :firmware "0.0.0+ ounceOnly" :layout "ns2/23.0.1")

(defipc-command "nn::hid::IHidSystemServer" 12010 "SetButtonConfigLeft"
  :unserved t :nosig t :firmware "11.0.0-17.0.1")

(defipc-command "nn::hid::IHidTemporaryServer" 0 "GetConsoleSixAxisSensorCalibrationValues"
  :unserved t :nosig t :firmware "0.0.0+")
