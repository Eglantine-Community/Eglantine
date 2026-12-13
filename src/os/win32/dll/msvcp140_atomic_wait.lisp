;;;; msvcp140_atomic_wait.lisp - msvcp140_atomic_wait.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/msvcp140_atomic_wait/msvcp140_atomic_wait.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "msvcp140_atomic_wait.dll" :path "C:\\Windows\\System32\\msvcp140_atomic_wait.dll")

;;; STUBS (tools/winspec): 32. A stub says its name at its first call and returns 0.
(defwin32-stdcall "__std_acquire_shared_mutex_for_instance" :ret :addr :args ((ptr :addr)) :win-ret win-shared_mutex* :win-args (win-void*))
(defwin32-stub "__std_atomic_compare_exchange_128")
(defwin32-stub "__std_atomic_get_mutex")
(defwin32-stub "__std_atomic_has_cmpxchg16b")
(defwin32-stdcall "__std_atomic_notify_all_direct" :ret :void :args ((addr :addr)) :win-ret win-void :win-args (win-void*))
(defwin32-stub "__std_atomic_notify_all_indirect")
(defwin32-stdcall "__std_atomic_notify_one_direct" :ret :void :args ((addr :addr)) :win-ret win-void :win-args (win-void*))
(defwin32-stub "__std_atomic_notify_one_indirect")
(defwin32-stub "__std_atomic_set_api_level")
(defwin32-stdcall "__std_atomic_wait_direct" :ret :i32 :args ((addr :addr) (cmp :addr) (size :usize) (timeout :u32)) :win-ret win-bool :win-args (win-void* win-void* win-size_t win-dword))
(defwin32-stub "__std_atomic_wait_get_deadline")
(defwin32-stub "__std_atomic_wait_get_remaining_timeout")
(defwin32-stub "__std_atomic_wait_indirect")
(defwin32-stdcall "__std_bulk_submit_threadpool_work" :ret :void :args ((work :addr) (count :usize)) :win-ret win-void :win-args (win-ptp_work win-size_t))
(defwin32-stdcall "__std_calloc_crt" :ret :addr :args ((count :usize) (size :usize)) :win-ret win-void* :win-args (win-size_t win-size_t))
(defwin32-stdcall "__std_close_threadpool_work" :ret :void :args ((work :addr)) :win-ret win-void :win-args (win-ptp_work))
(defwin32-stdcall "__std_create_threadpool_work" :ret :addr :args ((callback :addr) (context :addr) (environ :addr)) :win-ret win-ptp_work :win-args (win-ptp_work_callback win-void* win-ptp_callback_environ))
(defwin32-stdcall "__std_execution_wait_on_uchar" :ret :void :args ((addr :addr) (val :u8)) :win-ret win-void :win-args (win-void* win-unsigned-char))
(defwin32-stdcall "__std_execution_wake_by_address_all" :ret :void :args ((addr :addr)) :win-ret win-void :win-args (win-void*))
(defwin32-stdcall "__std_free_crt" :ret :void :args ((ptr :addr)) :win-ret win-void :win-args (win-void*))
(defwin32-stdcall "__std_parallel_algorithms_hw_threads" :ret :u32 :args () :win-ret win-unsigned-int :win-args ())
(defwin32-stdcall "__std_release_shared_mutex_for_instance" :ret :void :args ((ptr :addr)) :win-ret win-void :win-args (win-void*))
(defwin32-stdcall "__std_submit_threadpool_work" :ret :void :args ((work :addr)) :win-ret win-void :win-args (win-ptp_work))
(defwin32-stdcall "__std_tzdb_delete_current_zone" :ret :void :args ((c :addr)) :win-ret win-void :win-args (win-struct-tzdb_current_zone*))
(defwin32-stdcall "__std_tzdb_delete_leap_seconds" :ret :void :args ((l :addr)) :win-ret win-void :win-args (win-struct-tzdb_leap_second*))
(defwin32-stub "__std_tzdb_delete_sys_info")
(defwin32-stdcall "__std_tzdb_delete_time_zones" :ret :void :args ((z :addr)) :win-ret win-void :win-args (win-struct-tzdb_time_zones*))
(defwin32-stdcall "__std_tzdb_get_current_zone" :ret :addr :args () :win-ret win-struct-tzdb_current_zone* :win-args ())
(defwin32-stdcall "__std_tzdb_get_leap_seconds" :ret :addr :args ((prev-size :usize) (new-size :addr)) :win-ret win-struct-tzdb_leap_second* :win-args (win-size_t win-size_t*))
(defwin32-stub "__std_tzdb_get_sys_info")
(defwin32-stdcall "__std_tzdb_get_time_zones" :ret :addr :args () :win-ret win-struct-tzdb_time_zones* :win-args ())
(defwin32-stdcall "__std_wait_for_threadpool_work_callbacks" :ret :void :args ((work :addr) (cancel :i32)) :win-ret win-void :win-args (win-ptp_work win-bool))
