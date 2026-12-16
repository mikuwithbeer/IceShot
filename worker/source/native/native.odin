package native

import "core:c"

Unsafe_Point2D :: struct {
	x: c.double,
	y: c.double,
}

Unsafe_Area2D :: struct {
	x:      c.double,
	y:      c.double,
	width:  c.double,
	height: c.double,
}

Unsafe_Capture :: struct {
	data:   rawptr,
	length: c.size_t,
	width:  c.size_t,
	height: c.size_t,
	stride: c.size_t,
}

Unsafe_Image :: struct {
	data:   rawptr,
	width:  c.size_t,
	height: c.size_t,
}

foreign import native "../../output/native.o"

@(default_calling_convention = "c", require_results)
foreign native {
	@(link_name = "init_capture")
	unsafe_init_capture :: proc() -> c.bool ---

	@(link_name = "size_capture")
	unsafe_size_capture :: proc(point: ^Unsafe_Point2D) -> c.bool ---

	@(link_name = "load_capture")
	unsafe_load_capture :: proc(position: Unsafe_Point2D, size: Unsafe_Point2D, capture: ^Unsafe_Capture) -> c.bool ---

	@(link_name = "free_capture")
	unsafe_free_capture :: proc(result: ^Unsafe_Capture) ---

	@(link_name = "crop_image")
	unsafe_crop_image :: proc(image: Unsafe_Image, area: Unsafe_Area2D, capture: ^Unsafe_Capture) -> c.bool ---

	@(link_name = "copy_value")
	unsafe_copy_value :: proc(content: cstring) -> c.bool ---

	@(link_name = "copy_image")
	unsafe_copy_image :: proc(image: Unsafe_Image) -> c.bool ---

	@(link_name = "copy_vision")
	unsafe_copy_vision :: proc(image: Unsafe_Image, is_barcode: c.bool) -> c.bool ---

	@(link_name = "share_image")
	unsafe_share_image :: proc(image: Unsafe_Image, token: cstring) -> c.bool ---

	@(link_name = "save_image")
	unsafe_save_image :: proc(image: Unsafe_Image) -> c.bool ---

	@(link_name = "dark_mode")
	unsafe_dark_mode :: proc() -> c.bool ---

	@(link_name = "error_box")
	unsafe_error_box :: proc(content: cstring) ---

	@(link_name = "navigate_box")
	unsafe_navigate_box :: proc(path: cstring) ---
}
