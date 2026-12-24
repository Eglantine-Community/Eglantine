;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2021 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defsettings :namespace "")

(defcategory "Android" :section "Android")
(defcategory "Audio" :section "Audio")
(defcategory "Core" :section "Core")
(defcategory "Cpu" :section "Cpu")
(defcategory "Overlay" :section "Overlay")
(defcategory "Renderer" :section "Renderer")
(defcategory "RendererAdvanced" :section "Renderer")
(defcategory "RendererHacks" :section "Renderer")
(defcategory "RendererExtensions" :section "Renderer")
(defcategory "RendererDebug" :section "Renderer")
(defcategory "System" :section "System")
(defcategory "SystemAudio" :section "System")
(defcategory "DataStorage" :section "Data Storage")
(defcategory "Debugging" :section "Debugging")
(defcategory "DebuggingGraphics" :section "Debugging")
(defcategory "GpuDriver" :section "GpuDriver")
(defcategory "Miscellaneous" :section "Miscellaneous")
(defcategory "Network" :section "Network")
(defcategory "WebService" :section "WebService")
(defcategory "AddOns" :section "DisabledAddOns")
(defcategory "Controls" :section "Controls")
(defcategory "Ui" :section "UI")
(defcategory "UiAudio" :section "UiAudio")
(defcategory "UiGeneral" :section "UI")
(defcategory "UiLayout" :section "UILayout")
(defcategory "UiGameList" :section "UIGameList")
(defcategory "Screenshots" :section "Screenshots")
(defcategory "Shortcuts" :section "Shortcuts")
(defcategory "Multiplayer" :section "Multiplayer")
(defcategory "Services" :section "Services")
(defcategory "Paths" :section "Paths")
(defcategory "LibraryApplet" :section "LibraryApplet")
(defcategory "RendererMemory" :section "Renderer")

(defplainenum "RestartRequirement" (:underlying "u8" :scoped t)
  "None" "Game" "Emulator")

(defplainenum "Specialization" (:underlying "u8" :scoped nil)
  ("Default" :value 0) "Time" "Hex" "List" "RuntimeList" "Scalar" "Countable" "Paired" "Radio"
  ("Percentage" :value (cxx "(1 << SpecializationAttributeOffset)")))

(defenum "AudioEngine" ("Auto" :name "auto") ("Cubeb" :name "cubeb") ("Sdl3" :name "sdl3")
  ("Null" :name "null"))

(defenum "AudioMode" "Mono" "Stereo" "Surround")

(defenum "Language" "Japanese" "EnglishAmerican" "French" "German" "Italian" "Spanish" "Chinese"
  "Korean" "Dutch" "Portuguese" "Russian" "Taiwanese" "EnglishBritish" "FrenchCanadian"
  "SpanishLatin" "ChineseSimplified" "ChineseTraditional" "PortugueseBrazilian" "Polish" "Thai")

(defenum "Region" "Japan" "Usa" "Europe" "Australia" "China" "Korea" "Taiwan")

(defenum "TimeZone" "Auto" "Default" "Cet" "Cst6Cdt" "Cuba" "Eet" "Egypt" "Eire" "Est" "Est5Edt"
  "Gb" "GbEire" "Gmt" "GmtPlusZero" "GmtMinusZero" "GmtZero" "Greenwich" "Hongkong" "Hst" "Iceland"
  "Iran" "Israel" "Jamaica" "Japan" "Kwajalein" "Libya" "Met" "Mst" "Mst7Mdt" "Navajo" "Nz"
  "NzChat" "Poland" "Portugal" "Prc" "Pst8Pdt" "Roc" "Rok" "Singapore" "Turkey" "Uct" "Universal"
  "Utc" "WSu" "Wet" "Zulu")

(defenum "AnisotropyMode" "Automatic" "Default" "X2" "X4" "X8" "X16")

(defenum "AstcDecodeMode" "Cpu" "Gpu" "CpuAsynchronous")

(defenum "AstcRecompression" "Uncompressed" "Bc1" "Bc3")

(defenum "FramePacingMode" "Target_Auto" "Target_30" "Target_60" "Target_90" "Target_120")

(defenum "VSyncMode" "Immediate" "Mailbox" "Fifo" "FifoRelaxed")

(defenum "VramUsageMode" "Conservative" "Aggressive")

(defenum "RendererBackend" "OpenGL_GLSL" "Vulkan" "Null" "OpenGL_GLASM" "OpenGL_SPIRV")

(defenum "GpuAccuracy" "Low" "High")

(defenum "DmaAccuracy" "Default" "Unsafe" "Safe")

(defenum "GpuFenceBehavior" "Default" "Immediate" "Balanced" "Accurate")

(defenum "CpuBackend" ("Nce" :value 1) ("ScarletNx" :value 2))

(defenum "CpuClock" "Normal" "Boost" "Overclock")

(defenum "MemoryLayout" "Memory_4Gb" "Memory_6Gb" "Memory_8Gb" "Memory_10Gb" "Memory_12Gb")

(defenum "ConfirmStop" "Ask_Always" "Ask_Based_On_Game" "Ask_Never")

(defenum "FullscreenMode" "Borderless" "Exclusive")

(defenum "NvdecEmulation" "Off" "Cpu" "Gpu")

(defenum "ResolutionSetup" "Res1_4X" "Res1_2X" "Res3_4X" "Res1X" "Res5_4X" "Res3_2X" "Res2X"
  "Res3X" "Res4X" "Res5X" "Res6X" "Res7X" "Res8X")

(defenum "Nx2RenderTarget" "Legacy" "Target720p" "Target1080p" "Target1440p" "Target2160p")

(defenum "ScalingFilter" "NearestNeighbor" "Bilinear" "Bicubic" "Gaussian" "Lanczos" "ScaleForce"
  "Fsr" "Area" "ZeroTangent" "BSpline" "Mitchell" "Spline1" "Mmpx" "Sgsr" "SgsrEdge" "Fsr3")

(defenum "AntiAliasing" "None" "Fxaa" "Smaa")

(defenum "DlssQuality" "Performance" "Balanced" "Quality" "DLAA")

(defenum "AspectRatio" "R16_9" "R4_3" "R21_9" "R16_10" "Stretch")

(defenum "ConsoleMode" "Handheld" "Docked")

(defenum "AppletMode" "HLE" "LLE" "Disabled")

(defenum "SpirvOptimizeMode" "Never" "OnLoad" "Always")

(defenum "GpuClock" "Normal" "Boost" "Overclock")

(defenum "GpuUnswizzleSize" "VerySmall" "Small" "Normal" "Large" "VeryLarge")

(defenum "GpuUnswizzle" "VeryLow" "Low" "Normal" "Medium" "High")

(defenum "GpuUnswizzleChunk" "VeryLow" "Low" "Normal" "Medium" "High")

(defenum "TemperatureUnits" "Celsius" "Fahrenheit")

(defenum "ExtendedDynamicState" "Disabled" "EDS1" "EDS2" "EDS3")

(defenum "GpuLogLevel" "Off" "Errors" "Standard" "Verbose" "All")

(defenum "GameListMode" "TreeView" "GridView" "CarouselView")

(defenum "SpeedMode" "Standard" "Turbo" "Slow")

(defenum "FrameGenType" "Lsfg" "Fsr3")

(defenum "GraphicsPath" "Hle" "Emulated")

(defenum "Upscaler" "Auto" "Game" "Fsr" "Bilinear" "Dlss" "Dlaa")

(defenum "ColdHintMode" "Off" "WhenRamIsLow" "Always")

(defenum "MeshShaderMode" "Auto" "Native" "ComputeFallback")

(defenum "UpdateChannel" "Unset" "Stable" "ReleaseCandidate" "Daily")

(defenum "UpdateVariant" "Auto" "Standard" "Pgo")

(defmember "Linkage linkage{}")

(defswitchable "cabinet_applet_mode" :type "AppletMode"
  :default (enum "LLE")
  :category "LibraryApplet")

(defswitchable "controller_applet_mode" :type "AppletMode"
  :default (enum "HLE")
  :category "LibraryApplet")

(defsetting "data_erase_applet_mode" :type "AppletMode"
  :default (enum "HLE")
  :category "LibraryApplet")

(defswitchable "error_applet_mode" :type "AppletMode"
  :default (enum "LLE")
  :category "LibraryApplet")

(defsetting "net_connect_applet_mode" :type "AppletMode"
  :default (enum "LLE")
  :category "LibraryApplet")

(defswitchable "player_select_applet_mode" :type "AppletMode"
  :default (enum "LLE")
  :category "LibraryApplet")

(defswitchable "swkbd_applet_mode" :type "AppletMode"
  :default (enum "HLE")
  :category "LibraryApplet")

(defswitchable "mii_edit_applet_mode" :type "AppletMode"
  :default (enum "LLE")
  :category "LibraryApplet")

(defswitchable "web_applet_mode" :type "AppletMode"
  :default (enum "HLE")
  :category "LibraryApplet")

(defsetting "shop_applet_mode" :type "AppletMode"
  :default (enum "HLE")
  :category "LibraryApplet")

(defswitchable "photo_viewer_applet_mode" :type "AppletMode"
  :default (enum "LLE")
  :category "LibraryApplet")

(defswitchable "offline_web_applet_mode" :type "AppletMode"
  :default (enum "LLE")
  :category "LibraryApplet")

(defsetting "login_share_applet_mode" :type "AppletMode"
  :default (enum "HLE")
  :category "LibraryApplet")

(defsetting "wifi_web_auth_applet_mode" :type "AppletMode"
  :default (enum "HLE")
  :category "LibraryApplet")

(defsetting "my_page_applet_mode" :type "AppletMode"
  :default (enum "LLE")
  :category "LibraryApplet")

(defswitchable "enable_overlay" :type "bool"
  :default nil
  :category "LibraryApplet")

(defswitchable "sink_id" :type "AudioEngine"
  :default (cpp-cond ("defined(__ANDROID__)" (enum "Sdl3")) (t (enum "Auto")))
  :label "output_engine"
  :category "Audio"
  :specialization ("RuntimeList"))

(defswitchable "audio_output_device_id" :type "std::string"
  :default "auto"
  :label "output_device"
  :category "Audio"
  :specialization ("RuntimeList"))

(defswitchable "audio_input_device_id" :type "std::string"
  :default "auto"
  :label "input_device"
  :category "Audio"
  :specialization ("RuntimeList"))

(defswitchable "sound_index" :type "AudioMode"
  :ranged t
  :default (enum "Stereo")
  :category "SystemAudio"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "volume" :type "u8"
  :ranged t
  :default 100
  :min 0 :max 200
  :category "Audio"
  :specialization ("Scalar" "Percentage")
  :save t
  :runtime-modifiable t)

(defsetting "audio_muted" :type "bool"
  :ranged nil
  :default nil
  :category "Audio"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defsetting "dump_audio_commands" :type "bool"
  :ranged nil
  :default nil
  :category "Audio"
  :specialization ("Default")
  :save nil)

(defswitchable "use_multi_core" :type "bool"
  :default t
  :category "Core")

(defswitchable "memory_layout_mode" :type "MemoryLayout"
  :ranged t
  :default (enum "Memory_4Gb")
  :category "Core"
  :specialization ("Default")
  :save t)

(defswitchable "use_speed_limit" :type "bool"
  :default t
  :category "Core"
  :specialization ("Paired")
  :save t
  :runtime-modifiable t)

(defswitchable "speed_limit" :type "u16"
  :ranged t
  :default 100
  :min 0 :max 9999
  :category "Core"
  :specialization ("Countable" "Percentage")
  :save t
  :runtime-modifiable t
  :paired "use_speed_limit")

(defswitchable "slow_speed_limit" :type "u16"
  :ranged t
  :default 50
  :min 0 :max 9999
  :category "Core"
  :specialization ("Countable" "Percentage")
  :save t
  :runtime-modifiable t)

(defswitchable "turbo_speed_limit" :type "u16"
  :ranged t
  :default 200
  :min 0 :max 9999
  :category "Core"
  :specialization ("Countable" "Percentage")
  :save t
  :runtime-modifiable t)

(defsetting "current_speed_mode" :type "SpeedMode"
  :default (enum "Standard")
  :category "Core"
  :specialization ("Default")
  :save nil
  :runtime-modifiable t)

(defswitchable "sync_core_speed" :type "bool"
  :default nil
  :category "Core"
  :specialization ("Default"))

(defswitchable "save_states" :type "bool"
  :default nil
  :category "Core"
  :specialization ("Default")
  :save t
  :runtime-modifiable nil)

(defswitchable "cpu_backend" :type "CpuBackend"
  :ranged t
  :default (cpp-cond ("defined(HAS_NCE)" (enum "Nce")) (t (enum "ScarletNx")))
  :min (enum "Nce") :max (enum "ScarletNx")
  :category "Cpu")

(defswitchable "cpu_clock" :type "CpuClock"
  :default (enum "Normal")
  :label "fast_cpu_time"
  :category "System"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "use_custom_cpu_ticks" :type "bool"
  :default nil
  :category "Cpu"
  :specialization ("Paired")
  :save t
  :runtime-modifiable t)

(defswitchable "cpu_ticks" :type "u32"
  :ranged t
  :default 16000
  :min 77 :max 65535
  :category "Cpu"
  :specialization ("Countable")
  :save t
  :runtime-modifiable t
  :paired "use_custom_cpu_ticks")

(defswitchable "prefer_3d_vcache" :type "bool"
  :default t
  :category "Cpu"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "renderer_backend" :type "RendererBackend"
  :ranged t
  :default (cpp-cond ("defined(__sun__) || defined(__managarm__)" (enum "OpenGL_GLSL")) (t (enum "Vulkan")))
  :label "backend"
  :category "Renderer")

(defswitchable "vulkan_device" :type "u32"
  :default 0
  :category "Renderer"
  :specialization ("RuntimeList"))

(defswitchable "graphics_path" :type "GraphicsPath"
  :default (enum "Emulated")
  :category "Renderer"
  :specialization ("Default")
  :save t
  :runtime-modifiable nil)

(defswitchable "nvn_in_pass_queries" :type "bool"
  :default t
  :category "Renderer"
  :specialization ("Default")
  :save t
  :runtime-modifiable nil)

(defswitchable "nvn_pipeline_library" :type "bool"
  :default t
  :category "Renderer"
  :specialization ("Default")
  :save t
  :runtime-modifiable nil)

(defswitchable "nvn_sync_diet" :type "bool"
  :default t
  :category "Renderer"
  :specialization ("Default")
  :save t
  :runtime-modifiable nil)

(defswitchable "nvn_shader_refresh" :type "bool"
  :default nil
  :category "Renderer"
  :specialization ("Default")
  :save t
  :runtime-modifiable nil)

(defmember "ResolutionScalingInfo resolution_info{}")

(defswitchable "resolution_setup" :type "ResolutionSetup"
  :default (enum "Res1X")
  :category "Renderer")

(defswitchable "nx2_render_target" :type "Nx2RenderTarget"
  :default (enum "Legacy")
  :category "Renderer"
  :specialization ("Default")
  :save t
  :runtime-modifiable t
  :paired nil
  :restart "Game")

(defswitchable "vsync_mode" :type "VSyncMode"
  :ranged t
  :default (enum "Fifo")
  :label "use_vsync"
  :category "Renderer"
  :specialization ("RuntimeList")
  :save t
  :runtime-modifiable t)

(defswitchable "scaling_filter" :type "ScalingFilter"
  :default (enum "ScaleForce")
  :category "Renderer"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "fsr_sharpening_slider" :type "int"
  :ranged t
  :default (cpp-cond ("defined(__ANDROID__)" 0) (t 25))
  :min 0 :max 200
  :category "Renderer"
  :specialization ("Scalar" "Percentage")
  :save t
  :runtime-modifiable t)

(defswitchable "nvidia_dlss" :type "bool"
  :default nil
  :category "Renderer")

(defswitchable "nvidia_dlss_quality" :type "DlssQuality"
  :default (enum "Quality")
  :category "Renderer"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "aspect_ratio" :type "AspectRatio"
  :ranged t
  :default (enum "R16_9")
  :category "Renderer"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "anti_aliasing" :type "AntiAliasing"
  :default (enum "Fxaa")
  :category "Renderer"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "post_shader_chain" :type "std::string"
  :default (cxx "std::string()")
  :category "Renderer"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "post_shader_preset" :type "std::string"
  :default (cxx "std::string()")
  :category "Renderer"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "post_shader_enabled" :type "bool"
  :default t
  :category "Renderer"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "frame_gen" :type "bool"
  :default nil
  :category "Renderer"
  :specialization ("Default")
  :save t
  :runtime-modifiable nil)

(defswitchable "frame_gen_type" :type "FrameGenType"
  :default (enum "Fsr3")
  :category "Renderer"
  :specialization ("Default")
  :save t
  :runtime-modifiable nil
  :paired "frame_gen")

(defswitchable "frame_gen_multiplier" :type "u32"
  :ranged t
  :default 2
  :min 2 :max 4
  :category "Renderer"
  :specialization ("Countable")
  :save t
  :runtime-modifiable nil
  :paired "frame_gen")

(defswitchable "frame_gen_target_rate" :type "u32"
  :ranged t
  :default 0
  :min 0 :max 240
  :category "Renderer"
  :specialization ("Countable")
  :save t
  :runtime-modifiable t
  :paired "frame_gen")

(defswitchable "frame_gen_flow_scale_auto" :type "bool"
  :default t
  :category "Renderer"
  :specialization ("Default")
  :save t
  :runtime-modifiable nil
  :paired "frame_gen")

(defswitchable "frame_gen_flow_scale" :type "u32"
  :ranged t
  :default 75
  :min 25 :max 100
  :category "Renderer"
  :specialization ("Countable" "Percentage")
  :save t
  :runtime-modifiable t
  :paired "frame_gen")

(defswitchable "frame_gen_queue_target" :type "u32"
  :ranged t
  :default 0
  :min 0 :max 2
  :category "Renderer"
  :specialization ("Countable")
  :save t
  :runtime-modifiable nil
  :paired "frame_gen")

(defswitchable "frame_gen_dump_flow" :type "bool"
  :default nil
  :category "Renderer")

(defswitchable "use_asynchronous_gpu_emulation" :type "bool"
  :default t
  :category "Renderer")

(defswitchable "fullscreen_mode" :type "FullscreenMode"
  :ranged t
  :default (cpp-cond ("defined(_WIN32)" (enum "Borderless")) (t (enum "Exclusive")))
  :category "Renderer"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "fullscreen_on_launch" :type "bool"
  :default nil
  :category "Renderer")

(defswitchable "bg_red" :type "u8"
  :ranged nil
  :default 0
  :category "Renderer"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "bg_green" :type "u8"
  :ranged nil
  :default 0
  :category "Renderer"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "bg_blue" :type "u8"
  :ranged nil
  :default 0
  :category "Renderer"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "gpu_accuracy" :type "GpuAccuracy"
  :ranged t
  :default (cpp-cond ("defined(__ANDROID__)" (enum "Low")) (t (enum "High")))
  :category "RendererAdvanced"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defmember "GpuAccuracy current_gpu_accuracy{GpuAccuracy::High}")

(defswitchable "dma_accuracy" :type "DmaAccuracy"
  :ranged t
  :default (enum "Default")
  :category "RendererAdvanced"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "gpu_fence_behavior" :type "GpuFenceBehavior"
  :ranged t
  :default (enum "Default")
  :min (enum "Default") :max (enum "Accurate")
  :category "RendererAdvanced"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "vram_usage_mode" :type "VramUsageMode"
  :ranged t
  :default (enum "Conservative")
  :category "RendererAdvanced")

(defswitchable "vram_reserve_mib" :type "int"
  :ranged t
  :default -1
  :min -1 :max 4096
  :category "RendererAdvanced"
  :specialization ("Countable"))

(defswitchable "nvdec_emulation" :type "NvdecEmulation"
  :default (cpp-cond ("defined(__ANDROID__)" (enum "Cpu")) (t (enum "Gpu")))
  :category "RendererAdvanced")

(defswitchable "max_anisotropy" :type "AnisotropyMode"
  :ranged t
  :default (cpp-cond ("defined(__ANDROID__)" (enum "Default")) (t (enum "Automatic")))
  :category "RendererAdvanced")

(defswitchable "accelerate_astc" :type "AstcDecodeMode"
  :ranged t
  :default (enum "Gpu")
  :category "RendererAdvanced")

(defswitchable "frame_pacing_mode" :type "FramePacingMode"
  :ranged t
  :default (enum "Target_Auto")
  :min (enum "Target_Auto") :max (enum "Target_120")
  :category "RendererAdvanced"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "astc_recompression" :type "AstcRecompression"
  :ranged t
  :default (enum "Bc3")
  :category "RendererAdvanced")

(defswitchable "nvn_smart_bc" :type "bool"
  :default t
  :category "RendererAdvanced")

(defswitchable "sync_memory_operations" :type "bool"
  :default nil
  :category "RendererAdvanced"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "renderer_force_max_clock" :type "bool"
  :default nil
  :label "force_max_clock"
  :category "RendererAdvanced")

(defswitchable "use_disk_shader_cache" :type "bool"
  :default t
  :category "RendererAdvanced")

(defswitchable "use_vulkan_driver_pipeline_cache" :type "bool"
  :default t
  :category "RendererAdvanced"
  :specialization ("Default"))

(defswitchable "mesh_shader_mode" :type "MeshShaderMode"
  :default (enum "Auto")
  :category "RendererAdvanced")

(defswitchable "graphics_pipeline_library" :type "bool"
  :default nil
  :category "RendererAdvanced")

(defswitchable "force_maxwell_vertex" :type "bool"
  :default nil
  :category "RendererAdvanced")

(defsetting "private_driver_shader_cache" :type "bool"
  :default t
  :category "RendererAdvanced"
  :specialization ("Paired")
  :save t
  :runtime-modifiable nil
  :paired nil
  :restart "Emulator")

(defsetting "driver_shader_cache_size" :type "u32"
  :ranged t
  :default 10
  :min 1 :max 1024
  :category "RendererAdvanced"
  :specialization ("Countable")
  :save t
  :runtime-modifiable nil
  :paired "private_driver_shader_cache"
  :restart "Emulator")

(defsetting "cold_hint_mode" :type "ColdHintMode"
  :default (enum "WhenRamIsLow")
  :category "RendererMemory"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "enable_compute_pipelines" :type "bool"
  :default nil
  :category "RendererAdvanced")

(defswitchable "use_video_framerate" :type "bool"
  :default nil
  :category "RendererAdvanced")

(defswitchable "mkw_30fps" :type "bool"
  :default nil
  :category "RendererAdvanced")

(defswitchable "mkw_dynamic_fps" :type "bool"
  :default nil
  :category "RendererAdvanced")

(defswitchable "hyrule_dynamic_fps" :type "bool"
  :default nil
  :category "RendererAdvanced")

(defswitchable "hyrule_30fps" :type "bool"
  :default nil
  :category "RendererAdvanced")

(defswitchable "yoshi_sync_movie_submits" :type "bool"
  :default t
  :category "RendererAdvanced")

(defswitchable "use_reactive_flushing" :type "bool"
  :default (cpp-cond ("defined(__ANDROID__)" nil) (t t))
  :category "RendererAdvanced")

(defswitchable "barrier_feedback_loops" :type "bool"
  :default t
  :category "RendererAdvanced")

(defswitchable "enable_buffer_history" :type "bool"
  :default nil
  :category "RendererAdvanced"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(cpp-when "defined(__ANDROID__)"
  (defswitchable "use_optimized_vertex_buffers" :type "bool"
    :default nil
    :category "RendererAdvanced"
    :specialization ("Default")
    :save t
    :runtime-modifiable t))

(defswitchable "gpu_clock" :type "GpuClock"
  :default (enum "Boost")
  :label "fast_gpu_time"
  :category "System"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "skip_cpu_inner_invalidation" :type "bool"
  :default nil
  :category "RendererHacks"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "async_presentation" :type "bool"
  :default (cpp-cond ("defined(__ANDROID__)" t) (t nil))
  :category "RendererHacks")

(defswitchable "fix_bloom_effects" :type "bool"
  :default nil
  :category "RendererHacks")

(defswitchable "emulate_bgr565" :type "bool"
  :default nil
  :category "RendererHacks")

(defswitchable "use_asynchronous_shaders" :type "bool"
  :default t
  :category "RendererHacks")

(defswitchable "gpu_unswizzle_texture_size" :type "GpuUnswizzleSize"
  :default (enum "Large")
  :category "RendererHacks"
  :specialization ("Default"))

(defswitchable "gpu_unswizzle_stream_size" :type "GpuUnswizzle"
  :default (enum "Medium")
  :category "RendererHacks"
  :specialization ("Default"))

(defswitchable "gpu_unswizzle_chunk_size" :type "GpuUnswizzleChunk"
  :default (enum "Medium")
  :category "RendererHacks"
  :specialization ("Default"))

(defswitchable "gpu_unswizzle_enabled" :type "bool"
  :default nil
  :category "RendererHacks")

(defswitchable "dyna_state" :type "ExtendedDynamicState"
  :default (cpp-cond ("defined(__ANDROID__)" (enum "Disabled")) ("defined(__APPLE__)" (enum "Disabled")) (t (enum "EDS2")))
  :category "RendererExtensions")

(defswitchable "sample_shading" :type "u32"
  :ranged t
  :default 0
  :min 0 :max 100
  :label "sample_shading_fraction"
  :category "RendererExtensions"
  :specialization ("Scalar"))

(defswitchable "vertex_input_dynamic_state" :type "bool"
  :default (cpp-cond ("defined(__ANDROID__)" nil) (t t))
  :category "RendererExtensions")

(defsetting "renderer_debug" :type "bool"
  :default nil
  :label "debug"
  :category "RendererDebug")

(defsetting "renderer_shader_feedback" :type "bool"
  :default nil
  :label "shader_feedback"
  :category "RendererDebug")

(defsetting "enable_nsight_aftermath" :type "bool"
  :default nil
  :label "nsight_aftermath"
  :category "RendererDebug")

(defsetting "disable_shader_loop_safety_checks" :type "bool"
  :default nil
  :category "RendererDebug")

(defsetting "enable_renderdoc_hotkey" :type "bool"
  :default nil
  :label "renderdoc_hotkey"
  :category "RendererDebug")

(cpp-when "defined(__ANDROID__) && defined(ARCHITECTURE_arm64)"
  (defsetting "patch_old_qcom_drivers" :type "bool"
    :default nil
    :category "RendererDebug"))

(defswitchable "disable_buffer_reorder" :type "bool"
  :default nil
  :category "RendererDebug"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defswitchable "language_index" :type "Language"
  :ranged t
  :default (enum "EnglishAmerican")
  :category "System")

(defswitchable "region_index" :type "Region"
  :ranged t
  :default (enum "Usa")
  :category "System")

(defswitchable "time_zone_index" :type "TimeZone"
  :ranged t
  :default (enum "Auto")
  :category "System")

(defsetting "serial_battery" :type "u32"
  :default 0
  :category "Debugging")

(defsetting "serial_unit" :type "u32"
  :default 0
  :category "Debugging")

(defswitchable "custom_rtc_enabled" :type "bool"
  :default nil
  :category "System"
  :specialization ("Paired")
  :save t
  :runtime-modifiable t)

(defswitchable "custom_rtc" :type "s64"
  :default 0
  :category "System"
  :specialization ("Time")
  :save nil
  :runtime-modifiable t
  :paired "custom_rtc_enabled")

(defswitchable "custom_rtc_offset" :type "s64"
  :ranged t
  :default 0
  :min (cxx "(std::numeric_limits<int>::min)()") :max (cxx "(std::numeric_limits<int>::max)()")
  :category "System"
  :specialization ("Countable")
  :save t
  :runtime-modifiable t)

(defswitchable "rng_seed_enabled" :type "bool"
  :default nil
  :category "System"
  :specialization ("Paired")
  :save t
  :runtime-modifiable t
  :paired nil
  :restart "Game")

(defswitchable "rng_seed" :type "u32"
  :default 0
  :category "System"
  :specialization ("Hex")
  :save t
  :runtime-modifiable t
  :paired "rng_seed_enabled"
  :restart "Game")

(defsetting "device_name" :type "std::string"
  :default "Eglantine"
  :category "System"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defsetting "current_user" :type "s32"
  :default 0
  :category "System")

(defswitchable "use_docked_mode" :type "ConsoleMode"
  :default (enum "Handheld")
  :category "System"
  :specialization ("Radio")
  :save t
  :runtime-modifiable t)

(defmember "InputSetting<std::array<PlayerInput, 10>> players")

(defsetting "disable_wgi_xinput" :type "bool"
  :default nil
  :category "Controls"
  :specialization ("Default")
  :save (cpp-cond ("defined(_WIN32)" t) (t nil)))

(defsetting "enable_raw_input" :type "bool"
  :default nil
  :category "Controls"
  :specialization ("Default")
  :save (cpp-cond ("defined(_WIN32)" t) (t nil)))

(defsetting "controller_navigation" :type "bool"
  :default t
  :category "Controls")

(defsetting "enable_joycon_driver" :type "bool"
  :default t
  :category "Controls")

(defsetting "enable_procon_driver" :type "bool"
  :default nil
  :category "Controls")

(defswitchable "vibration_enabled" :type "bool"
  :default t
  :category "Controls")

(defswitchable "enable_accurate_vibrations" :type "bool"
  :default nil
  :category "Controls")

(defsetting "hd_rumble_enabled" :type "bool"
  :default t
  :category "Controls")

(defsetting "hd_rumble_warn_count" :type "int"
  :default 0
  :category "Controls")

(defmember "std::atomic<int> nx2_active_mode{0}")

(defsetting "renhdrum_available" :type "bool"
  :default nil
  :category "Controls"
  :specialization ("Default")
  :save nil)

(defswitchable "hd_rumble_gain" :type "int"
  :default 100
  :category "Controls")

(defswitchable "hd_rumble_low_boost" :type "int"
  :default 0
  :category "Controls")

(defsetting "hd_rumble_usb_interval_ms" :type "int"
  :default 15
  :category "Controls")

(defsetting "hd_rumble_envelope_5ms" :type "bool"
  :default t
  :category "Controls")

(defsetting "hd_rumble_frequency_in_packet" :type "bool"
  :default t
  :category "Controls")

(defsetting "hd_rumble_crisp_notes" :type "bool"
  :default t
  :category "Controls")

(defsetting "hd_rumble_bluetooth_level" :type "int"
  :default 3
  :category "Controls")

(defsetting "hd_rumble_bt_after_input" :type "bool"
  :default t
  :category "Controls")

(defsetting "hd_rumble_bt_fast" :type "bool"
  :default t
  :category "Controls")

(defsetting "hd_rumble_bt_crisp_notes" :type "bool"
  :default t
  :category "Controls")

(defsetting "hd_rumble_bt_mode" :type "int"
  :default 0
  :category "Controls")

(defsetting "hd_rumble_usb_no_queue" :type "bool"
  :default t
  :category "Controls")

(defsetting "hd_rumble_frequency_both_bands" :type "bool"
  :default t
  :category "Controls")

(defsetting "hd_rumble_usb_auto_slow" :type "bool"
  :default t
  :category "Controls")

(defsetting "dualsense_hd_haptics" :type "bool"
  :default t
  :category "Controls")

(defsetting "dualsense_speaker_volume" :type "int"
  :default 60
  :category "Controls")

(defsetting "dualsense_haptics_enabled" :type "bool"
  :default t
  :category "Controls")

(defsetting "dualsense_haptics_volume" :type "int"
  :default 100
  :category "Controls")

(defsetting "dualsense_crisp_notes" :type "bool"
  :default t
  :category "Controls")

(defsetting "xbox_rumble_enabled" :type "bool"
  :default t
  :category "Controls")

(defsetting "xbox_motor_strength" :type "int"
  :default 100
  :category "Controls")

(defsetting "xbox_rumble_mode" :type "int"
  :default 0
  :category "Controls")

(defsetting "xbox_detail_mix" :type "int"
  :default 50
  :category "Controls")

(defsetting "xbox_hit_accents" :type "int"
  :default 50
  :category "Controls")

(defsetting "xbox_trigger_mix" :type "int"
  :default 20
  :category "Controls")

(defswitchable "motion_enabled" :type "bool"
  :default t
  :category "Controls")

(defsetting "udp_input_servers" :type "std::string"
  :default "127.0.0.1:26760"
  :category "Controls")

(defsetting "enable_udp_controller" :type "bool"
  :default nil
  :category "Controls")

(defsetting "pause_tas_on_load" :type "bool"
  :default t
  :category "Controls")

(defsetting "tas_enable" :type "bool"
  :default nil
  :category "Controls")

(defsetting "tas_loop" :type "bool"
  :default nil
  :category "Controls")

(defsetting "tas_show_recording_dialog" :type "bool"
  :default t
  :category "Controls")

(defsetting "mouse_panning" :type "bool"
  :default nil
  :category "Controls"
  :specialization ("Default")
  :save nil)

(defsetting "mouse_panning_sensitivity" :type "u8"
  :ranged t
  :default 50
  :min 1 :max 100
  :category "Controls")

(defsetting "mouse_enabled" :type "bool"
  :default nil
  :category "Controls")

(defsetting "mouse_panning_x_sensitivity" :type "u8"
  :ranged t
  :default 50
  :min 1 :max 100
  :category "Controls")

(defsetting "mouse_panning_y_sensitivity" :type "u8"
  :ranged t
  :default 50
  :min 1 :max 100
  :category "Controls")

(defsetting "mouse_panning_deadzone_counterweight" :type "u8"
  :ranged t
  :default 20
  :min 0 :max 100
  :category "Controls")

(defsetting "mouse_panning_decay_strength" :type "u8"
  :ranged t
  :default 18
  :min 0 :max 100
  :category "Controls")

(defsetting "mouse_panning_min_decay" :type "u8"
  :ranged t
  :default 6
  :min 0 :max 100
  :category "Controls")

(defsetting "emulate_analog_keyboard" :type "bool"
  :default nil
  :category "Controls")

(defsetting "keyboard_enabled" :type "bool"
  :default nil
  :category "Controls")

(defsetting "debug_pad_enabled" :type "bool"
  :default nil
  :category "Controls")

(defmember "ButtonsRaw debug_pad_buttons")

(defmember "AnalogsRaw debug_pad_analogs")

(defmember "TouchscreenInput touchscreen")

(defsetting "touch_device" :type "std::string"
  :default "min_x:100,min_y:50,max_x:1800,max_y:850"
  :category "Controls")

(defsetting "touch_from_button_map_index" :type "u32"
  :default 0
  :label "touch_from_button_map"
  :category "Controls")

(defmember "std::vector<TouchFromButtonMap> touch_from_button_maps")

(defsetting "enable_ring_controller" :type "bool"
  :default t
  :category "Controls")

(defmember "RingconRaw ringcon_analogs")

(defsetting "enable_ir_sensor" :type "bool"
  :default nil
  :category "Controls")

(defsetting "ir_sensor_device" :type "std::string"
  :default "auto"
  :category "Controls")

(defsetting "random_amiibo_id" :type "bool"
  :default nil
  :category "Controls")

(defsetting "use_virtual_sd" :type "bool"
  :default t
  :category "DataStorage")

(defsetting "gamecard_inserted" :type "bool"
  :default nil
  :category "DataStorage")

(defsetting "gamecard_current_game" :type "bool"
  :default nil
  :category "DataStorage")

(defsetting "gamecard_path" :type "std::string"
  :default (cxx "std::string()")
  :category "DataStorage")

(defsetting "ext_content_from_game_dirs" :type "bool"
  :default t
  :category "DataStorage")

(defmember "std::vector<std::string> external_content_dirs")

(defmember "bool record_frame_times")

(defsetting "use_gdbstub" :type "bool"
  :default nil
  :category "Debugging")

(defsetting "gdbstub_port" :type "u16"
  :default 6543
  :category "Debugging")

(defsetting "enable_mcp_server" :type "bool"
  :default nil
  :category "Debugging"
  :specialization ("Default")
  :save t
  :runtime-modifiable nil
  :paired nil
  :restart "None")

(defsetting "mcp_port" :type "u16"
  :default 6544
  :category "Debugging"
  :specialization ("Default")
  :save t
  :runtime-modifiable nil
  :paired nil
  :restart "None")

(defsetting "mcp_allow_writes" :type "bool"
  :default nil
  :category "Debugging"
  :specialization ("Default")
  :save t
  :runtime-modifiable nil
  :paired nil
  :restart "None")

(defsetting "mcp_token" :type "std::string"
  :default (cxx "std::string{}")
  :category "Debugging"
  :specialization ("Default")
  :save t
  :runtime-modifiable nil
  :paired nil
  :restart "None")

(defsetting "mcp_debug_server" :type "bool"
  :default nil
  :category "Debugging")

(defsetting "mcp_debug_server_port" :type "u16"
  :default 6545
  :category "Debugging")

(defswitchable "program_args" :type "std::string"
  :default (cxx "std::string()")
  :category "Debugging"
  :specialization ("Default")
  :save t
  :runtime-modifiable nil)

(defsetting "dump_exefs" :type "bool"
  :default nil
  :category "Debugging")

(defsetting "dump_nso" :type "bool"
  :default nil
  :category "Debugging")

(defsetting "dump_guest_shaders" :type "bool"
  :default nil
  :category "DebuggingGraphics"
  :specialization ("Default")
  :save nil)

(defsetting "dump_macros" :type "bool"
  :default nil
  :category "DebuggingGraphics"
  :specialization ("Default")
  :save nil)

(defsetting "enable_fs_access_log" :type "bool"
  :default nil
  :category "Debugging")

(defsetting "reporting_services" :type "bool"
  :default nil
  :category "Debugging"
  :specialization ("Default")
  :save nil)

(defsetting "quest_flag" :type "bool"
  :default nil
  :category "Debugging")

(defsetting "use_dev_keys" :type "bool"
  :default nil
  :category "Debugging")

(defsetting "disable_macro_jit" :type "bool"
  :default nil
  :category "DebuggingGraphics")

(defsetting "disable_macro_hle" :type "bool"
  :default nil
  :category "DebuggingGraphics")

(defsetting "extended_logging" :type "bool"
  :default nil
  :category "Debugging"
  :specialization ("Default")
  :save nil)

(defsetting "use_debug_asserts" :type "bool"
  :default nil
  :category "Debugging")

(defsetting "use_auto_stub" :type "bool"
  :default nil
  :category "Debugging")

(defsetting "enable_all_controllers" :type "bool"
  :default nil
  :category "Debugging")

(defsetting "perform_vulkan_check" :type "bool"
  :default t
  :category "Debugging"
  :specialization ("Default")
  :save t
  :runtime-modifiable nil
  :paired nil
  :restart "Emulator")

(defsetting "disable_web_applet" :type "bool"
  :default t
  :category "Debugging")

(defsetting "gpu_log_level" :type "GpuLogLevel"
  :default (enum "Off")
  :category "Debugging")

(defsetting "gpu_log_vulkan_calls" :type "bool"
  :default t
  :category "Debugging")

(defsetting "gpu_log_shader_dumps" :type "bool"
  :default nil
  :category "Debugging")

(defsetting "gpu_log_memory_tracking" :type "bool"
  :default t
  :category "Debugging")

(defsetting "gpu_log_driver_debug" :type "bool"
  :default t
  :category "Debugging")

(defsetting "gpu_log_ring_buffer_size" :type "s32"
  :default 512
  :category "Debugging")

(defswitchable "debug_knobs" :type "u16"
  :ranged t
  :default 0
  :min 0 :max 65535
  :category "Debugging"
  :specialization ("Countable")
  :save t
  :runtime-modifiable t)

(defsetting "log_filter" :type "std::string"
  :default "*:Info"
  :category "Miscellaneous"
  :specialization ("Default")
  :save t
  :runtime-modifiable nil
  :paired nil
  :restart "None")

(defsetting "log_flush_line" :type "bool"
  :default nil
  :label "flush_line"
  :category "Miscellaneous"
  :specialization ("Default")
  :save t
  :runtime-modifiable t)

(defsetting "censor_username" :type "bool"
  :default t
  :category "Miscellaneous"
  :specialization ("Default")
  :save t
  :runtime-modifiable nil
  :paired nil
  :restart "None")

(defsetting "first_launch" :type "bool"
  :default t
  :category "Miscellaneous")

(defsetting "network_interface" :type "std::string"
  :default (cxx "std::string()")
  :category "Network")

(defswitchable "airplane_mode" :type "bool"
  :default t
  :category "Network")

(defsetting "web_api_url" :type "std::string"
  :default "api.ynet-fun.xyz"
  :category "WebService")

(defsetting "eden_username" :type "std::string"
  :default "Eglantine"
  :category "WebService")

(defsetting "eden_token" :type "std::string"
  :default ""
  :category "WebService")

(defmember "std::map<u64, std::vector<std::string>> disabled_addons")

(defmember "bool use_squashed_iterated_blend")
