;;;; d3dx11_43.lisp - d3dx11_43.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/d3dx11_43/d3dx11_43.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "d3dx11_43.dll" :path "C:\\Windows\\System32\\d3dx11_43.dll")

;;; STUBS (tools/winspec): 44. A stub says its name at its first call and returns 0.
(defwin32-stdcall "D3DX11CheckVersion" :ret :i32 :args ((d3d-sdk-ver :u32) (d3dx-sdk-ver :u32)) :win-ret win-bool :win-args (win-uint win-uint))
(defwin32-stdcall "D3DX11CompileFromFileA" :ret :i32 :args ((filename :addr) (defines :addr) (include :addr) (entry-point :addr) (target :addr) (sflags :u32) (eflags :u32) (pump :addr) (shader :addr) (error-messages :addr) (hresult :addr)) :win-ret win-hresult :win-args (win-char* win-d3d10_shader_macro* win-id3d10include* win-char* win-char* win-uint win-uint win-id3dx11threadpump* win-id3d10blob** win-id3d10blob** win-hresult*))
(defwin32-stdcall "D3DX11CompileFromFileW" :ret :i32 :args ((filename :addr) (defines :addr) (include :addr) (entry-point :addr) (target :addr) (sflags :u32) (eflags :u32) (pump :addr) (shader :addr) (error-messages :addr) (hresult :addr)) :win-ret win-hresult :win-args (win-wchar* win-d3d10_shader_macro* win-id3d10include* win-char* win-char* win-uint win-uint win-id3dx11threadpump* win-id3d10blob** win-id3d10blob** win-hresult*))
(defwin32-stdcall "D3DX11CompileFromMemory" :ret :i32 :args ((data :addr) (data-size :usize) (filename :addr) (defines :addr) (include :addr) (entry-point :addr) (target :addr) (sflags :u32) (eflags :u32) (pump :addr) (shader :addr) (error-messages :addr) (hresult :addr)) :win-ret win-hresult :win-args (win-char* win-size_t win-char* win-d3d10_shader_macro* win-id3d10include* win-char* win-char* win-uint win-uint win-id3dx11threadpump* win-id3d10blob** win-id3d10blob** win-hresult*))
(defwin32-stub "D3DX11CompileFromResourceA")
(defwin32-stub "D3DX11CompileFromResourceW")
(defwin32-stub "D3DX11ComputeNormalMap")
(defwin32-stub "D3DX11CreateAsyncCompilerProcessor")
(defwin32-stdcall "D3DX11CreateAsyncFileLoaderA" :ret :i32 :args ((filename :addr) (loader :addr)) :win-ret win-hresult :win-args (win-char* win-id3dx11dataloader**))
(defwin32-stdcall "D3DX11CreateAsyncFileLoaderW" :ret :i32 :args ((filename :addr) (loader :addr)) :win-ret win-hresult :win-args (win-wchar* win-id3dx11dataloader**))
(defwin32-stdcall "D3DX11CreateAsyncMemoryLoader" :ret :i32 :args ((data :addr) (data-size :usize) (loader :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-id3dx11dataloader**))
(defwin32-stdcall "D3DX11CreateAsyncResourceLoaderA" :ret :i32 :args ((module :addr) (resource :addr) (loader :addr)) :win-ret win-hresult :win-args (win-hmodule win-char* win-id3dx11dataloader**))
(defwin32-stdcall "D3DX11CreateAsyncResourceLoaderW" :ret :i32 :args ((module :addr) (resource :addr) (loader :addr)) :win-ret win-hresult :win-args (win-hmodule win-wchar* win-id3dx11dataloader**))
(defwin32-stub "D3DX11CreateAsyncShaderPreprocessProcessor")
(defwin32-stdcall "D3DX11CreateAsyncShaderResourceViewProcessor" :ret :i32 :args ((device :addr) (load-info :addr) (processor :addr)) :win-ret win-hresult :win-args (win-id3d11device* win-d3dx11_image_load_info* win-id3dx11dataprocessor**))
(defwin32-stdcall "D3DX11CreateAsyncTextureInfoProcessor" :ret :i32 :args ((info :addr) (processor :addr)) :win-ret win-hresult :win-args (win-d3dx11_image_info* win-id3dx11dataprocessor**))
(defwin32-stdcall "D3DX11CreateAsyncTextureProcessor" :ret :i32 :args ((device :addr) (load-info :addr) (processor :addr)) :win-ret win-hresult :win-args (win-id3d11device* win-d3dx11_image_load_info* win-id3dx11dataprocessor**))
(defwin32-stdcall "D3DX11CreateShaderResourceViewFromFileA" :ret :i32 :args ((device :addr) (src-file :addr) (load-info :addr) (pump :addr) (srv :addr) (hresult :addr)) :win-ret win-hresult :win-args (win-id3d11device* win-char* win-d3dx11_image_load_info* win-id3dx11threadpump* win-id3d11shaderresourceview** win-hresult*))
(defwin32-stdcall "D3DX11CreateShaderResourceViewFromFileW" :ret :i32 :args ((device :addr) (src-file :addr) (load-info :addr) (pump :addr) (srv :addr) (hresult :addr)) :win-ret win-hresult :win-args (win-id3d11device* win-wchar* win-d3dx11_image_load_info* win-id3dx11threadpump* win-id3d11shaderresourceview** win-hresult*))
(defwin32-stdcall "D3DX11CreateShaderResourceViewFromMemory" :ret :i32 :args ((device :addr) (src-data :addr) (src-data-size :usize) (load-info :addr) (pump :addr) (srv :addr) (hresult :addr)) :win-ret win-hresult :win-args (win-id3d11device* win-void* win-size_t win-d3dx11_image_load_info* win-id3dx11threadpump* win-id3d11shaderresourceview** win-hresult*))
(defwin32-stdcall "D3DX11CreateShaderResourceViewFromResourceA" :ret :i32 :args ((device :addr) (module :addr) (resource :addr) (load-info :addr) (pump :addr) (srv :addr) (hresult :addr)) :win-ret win-hresult :win-args (win-id3d11device* win-hmodule win-char* win-d3dx11_image_load_info* win-id3dx11threadpump* win-id3d11shaderresourceview** win-hresult*))
(defwin32-stdcall "D3DX11CreateShaderResourceViewFromResourceW" :ret :i32 :args ((device :addr) (module :addr) (resource :addr) (load-info :addr) (pump :addr) (srv :addr) (hresult :addr)) :win-ret win-hresult :win-args (win-id3d11device* win-hmodule win-wchar* win-d3dx11_image_load_info* win-id3dx11threadpump* win-id3d11shaderresourceview** win-hresult*))
(defwin32-stdcall "D3DX11CreateTextureFromFileA" :ret :i32 :args ((device :addr) (src-file :addr) (load-info :addr) (pump :addr) (texture :addr) (hresult :addr)) :win-ret win-hresult :win-args (win-id3d11device* win-char* win-d3dx11_image_load_info* win-id3dx11threadpump* win-id3d11resource** win-hresult*))
(defwin32-stdcall "D3DX11CreateTextureFromFileW" :ret :i32 :args ((device :addr) (src-file :addr) (load-info :addr) (pump :addr) (texture :addr) (hresult :addr)) :win-ret win-hresult :win-args (win-id3d11device* win-wchar* win-d3dx11_image_load_info* win-id3dx11threadpump* win-id3d11resource** win-hresult*))
(defwin32-stdcall "D3DX11CreateTextureFromMemory" :ret :i32 :args ((device :addr) (data :addr) (data-size :usize) (load-info :addr) (pump :addr) (texture :addr) (hresult :addr)) :win-ret win-hresult :win-args (win-id3d11device* win-void* win-size_t win-d3dx11_image_load_info* win-id3dx11threadpump* win-id3d11resource** win-hresult*))
(defwin32-stdcall "D3DX11CreateTextureFromResourceA" :ret :i32 :args ((device :addr) (module :addr) (resource :addr) (load-info :addr) (pump :addr) (texture :addr) (hresult :addr)) :win-ret win-hresult :win-args (win-id3d11device* win-hmodule win-char* win-d3dx11_image_load_info* win-id3dx11threadpump* win-id3d11resource** win-hresult*))
(defwin32-stdcall "D3DX11CreateTextureFromResourceW" :ret :i32 :args ((device :addr) (module :addr) (resource :addr) (load-info :addr) (pump :addr) (texture :addr) (hresult :addr)) :win-ret win-hresult :win-args (win-id3d11device* win-hmodule win-wchar* win-d3dx11_image_load_info* win-id3dx11threadpump* win-id3d11resource** win-hresult*))
(defwin32-stdcall "D3DX11CreateThreadPump" :ret :i32 :args ((io-threads :u32) (proc-threads :u32) (pump :addr)) :win-ret win-hresult :win-args (win-uint win-uint win-id3dx11threadpump**))
(defwin32-stdcall "D3DX11FilterTexture" :ret :i32 :args ((context :addr) (texture :addr) (src-level :u32) (filter :u32)) :win-ret win-hresult :win-args (win-id3d11devicecontext* win-id3d11resource* win-uint win-uint))
(defwin32-stdcall "D3DX11GetImageInfoFromFileA" :ret :i32 :args ((src-file :addr) (pump :addr) (info :addr) (result :addr)) :win-ret win-hresult :win-args (win-char* win-id3dx11threadpump* win-d3dx11_image_info* win-hresult*))
(defwin32-stdcall "D3DX11GetImageInfoFromFileW" :ret :i32 :args ((src-file :addr) (pump :addr) (info :addr) (result :addr)) :win-ret win-hresult :win-args (win-wchar* win-id3dx11threadpump* win-d3dx11_image_info* win-hresult*))
(defwin32-stdcall "D3DX11GetImageInfoFromMemory" :ret :i32 :args ((src-data :addr) (src-data-size :usize) (pump :addr) (img-info :addr) (hresult :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-id3dx11threadpump* win-d3dx11_image_info* win-hresult*))
(defwin32-stdcall "D3DX11GetImageInfoFromResourceA" :ret :i32 :args ((module :addr) (resource :addr) (pump :addr) (info :addr) (result :addr)) :win-ret win-hresult :win-args (win-hmodule win-char* win-id3dx11threadpump* win-d3dx11_image_info* win-hresult*))
(defwin32-stdcall "D3DX11GetImageInfoFromResourceW" :ret :i32 :args ((module :addr) (resource :addr) (pump :addr) (info :addr) (result :addr)) :win-ret win-hresult :win-args (win-hmodule win-wchar* win-id3dx11threadpump* win-d3dx11_image_info* win-hresult*))
(defwin32-stdcall "D3DX11LoadTextureFromTexture" :ret :i32 :args ((context :addr) (src-texture :addr) (load-info :addr) (dst-texture :addr)) :win-ret win-hresult :win-args (win-id3d11devicecontext* win-id3d11resource* win-d3dx11_texture_load_info* win-id3d11resource*))
(defwin32-stub "D3DX11PreprocessShaderFromFileA")
(defwin32-stub "D3DX11PreprocessShaderFromFileW")
(defwin32-stub "D3DX11PreprocessShaderFromMemory")
(defwin32-stub "D3DX11PreprocessShaderFromResourceA")
(defwin32-stub "D3DX11PreprocessShaderFromResourceW")
(defwin32-stub "D3DX11SHProjectCubeMap")
(defwin32-stdcall "D3DX11SaveTextureToFileA" :ret :i32 :args ((context :addr) (texture :addr) (format :i32) (filename :addr)) :win-ret win-hresult :win-args (win-id3d11devicecontext* win-id3d11resource* win-d3dx11_image_file_format win-char*))
(defwin32-stdcall "D3DX11SaveTextureToFileW" :ret :i32 :args ((context :addr) (texture :addr) (format :i32) (filename :addr)) :win-ret win-hresult :win-args (win-id3d11devicecontext* win-id3d11resource* win-d3dx11_image_file_format win-wchar*))
(defwin32-stdcall "D3DX11SaveTextureToMemory" :ret :i32 :args ((context :addr) (texture :addr) (format :i32) (buffer :addr) (flags :u32)) :win-ret win-hresult :win-args (win-id3d11devicecontext* win-id3d11resource* win-d3dx11_image_file_format win-id3d10blob** win-uint))
