package action

import "../error"
import "../native"
import "../raylib"

import "core:fmt"
import "core:os"
import "core:strings"
import "core:time"

Crop :: struct {
	texture: raylib.Texture2D,
	area:    raylib.Rectangle,
}

Rectangle :: struct {
	texture: raylib.Texture2D,
	area:    raylib.Rectangle,
	empty:   bool,
	width:   i32,
	color:   raylib.Color,
}

Line :: struct {
	texture:    raylib.Texture2D,
	start, end: [2]f32,
	width:      i32,
	color:      raylib.Color,
}

Triangle :: struct {
	texture: raylib.Texture2D,
	point:   [3][2]f32,
	color:   raylib.Color,
}

Picker :: struct {
	mode:  i32,
	color: raylib.Color,
}

Rotate :: struct {
	texture: raylib.Texture2D,
}

Measure :: struct {
	dpi:  [2]f32,
	mode: i32,
	size: [2]i32,
}

Vision :: struct {
	texture: raylib.Texture2D,
	area:    raylib.Rectangle,
	mode:    i32,
}

Share :: struct {
	texture: raylib.Texture2D,
	token:   string,
}

Copy :: struct {
	texture: raylib.Texture2D,
}

Save :: struct {
	texture: raylib.Texture2D,
	home:    string,
	path:    string,
	format:  string,
	reveal:  bool,
}

Gallery :: struct {
	texture: raylib.Texture2D,
}

Action :: union {
	Crop,
	Rectangle,
	Line,
	Triangle,
	Picker,
	Rotate,
	Measure,
	Vision,
	Share,
	Copy,
	Save,
	Gallery,
}

Result :: struct {
	texture: raylib.Texture2D,
	width:   i32,
	height:  i32,
}

@(require_results)
crop :: proc(act: Crop) -> (Result, error.Error) {
	image := raylib.LoadImageFromTexture(act.texture)
	defer raylib.UnloadImage(image)

	unsafe_image := native.Unsafe_Image{image.data, uint(image.width), uint(image.height)}
	area := native.Unsafe_Area2D {
		f64(act.area.x),
		f64(act.area.y),
		f64(act.area.width),
		f64(act.area.height),
	}

	cropped: native.Unsafe_Capture
	if !native.unsafe_crop_image(unsafe_image, area, &cropped) {
		return {}, .Invalid_Area
	}

	defer native.unsafe_free_capture(&cropped)

	view := raylib.Image {
		data    = cropped.data,
		width   = i32(cropped.width),
		height  = i32(cropped.height),
		mipmaps = 1,
		format  = .Uncompressed_RGBA8888,
	}

	modified := raylib.LoadTextureFromImage(view)
	raylib.SetTextureFilter(modified, .BiLinear)

	return {width = modified.width, height = modified.height, texture = modified}, .None
}

@(require_results)
rectangle :: proc(act: Rectangle) -> (Result, error.Error) {
	image := raylib.LoadImageFromTexture(act.texture)
	defer raylib.UnloadImage(image)

	if act.empty {
		raylib.ImageDrawRectangleLinesEx(&image, act.area, act.width, act.color)
	} else {
		raylib.ImageDrawRectangleRec(&image, act.area, act.color)
	}

	modified := raylib.LoadTextureFromImage(image)
	raylib.SetTextureFilter(modified, .BiLinear)

	return {width = modified.width, height = modified.height, texture = modified}, .None
}

@(require_results)
line :: proc(act: Line) -> (Result, error.Error) {
	image := raylib.LoadImageFromTexture(act.texture)
	defer raylib.UnloadImage(image)

	raylib.ImageDrawLineEx(&image, act.start, act.end, act.width, act.color)

	modified := raylib.LoadTextureFromImage(image)
	raylib.SetTextureFilter(modified, .BiLinear)

	return {width = modified.width, height = modified.height, texture = modified}, .None
}

@(require_results)
triangle :: proc(act: Triangle) -> (Result, error.Error) {
	image := raylib.LoadImageFromTexture(act.texture)
	defer raylib.UnloadImage(image)

	raylib.ImageDrawTriangle(&image, act.point.x, act.point.y, act.point.z, act.color)

	modified := raylib.LoadTextureFromImage(image)
	raylib.SetTextureFilter(modified, .BiLinear)

	return {width = modified.width, height = modified.height, texture = modified}, .None
}

@(require_results)
picker :: proc(act: Picker, allocator := context.allocator) -> error.Error {
	content: string
	switch act.mode {
	case 1:
		content = fmt.aprintf(
			"rgb(%d, %d, %d)",
			act.color.r,
			act.color.g,
			act.color.b,
			allocator = allocator,
		)
	case 2:
		content = fmt.aprintf(
			"rgb(%d, %d, %d, %d)",
			act.color.r,
			act.color.g,
			act.color.b,
			act.color.a,
			allocator = allocator,
		)
	case 3:
		h, s, l := rgb_to_hsl(act.color)
		content = fmt.aprintf(
			"hsl(%.0f, %.0f%%, %.1f%%)",
			h,
			s * 100.0,
			l * 100.0,
			allocator = allocator,
		)
	case 4:
		c, m, y, k := rgb_to_cmyk(act.color)
		content = fmt.aprintf(
			"cmyk(%.1f%%, %.1f%%, %.1f%%, %.1f%%)",
			c * 100.0,
			m * 100.0,
			y * 100.0,
			k * 100.0,
			allocator = allocator,
		)
	case:
		// Default to hexadecimal formatting when no specific mode is selected.
		content = fmt.aprintf(
			"#%02X%02X%02X",
			act.color.r,
			act.color.g,
			act.color.b,
			allocator = allocator,
		)
	}

	defer delete(content, allocator = allocator)

	c_content, err := strings.clone_to_cstring(content, allocator = allocator)
	if err != .None {
		return .Out_Of_Memory
	}

	defer delete(c_content, allocator = allocator)

	ok := native.unsafe_copy_value(c_content)
	if !ok {
		return .Not_Permitted
	} else {
		return .None
	}
}

@(require_results)
rotate :: proc(act: Rotate) -> (Result, error.Error) {
	image := raylib.LoadImageFromTexture(act.texture)
	defer raylib.UnloadImage(image)

	raylib.ImageRotateCW(&image)

	modified := raylib.LoadTextureFromImage(image)
	raylib.SetTextureFilter(modified, .BiLinear)

	return {width = modified.width, height = modified.height, texture = modified}, .None
}

@(require_results)
measure :: proc(act: Measure, allocator := context.allocator) -> error.Error {
	content: string
	switch act.mode {
	case 1:
		points: [2]f32 = {f32(act.size.x), f32(act.size.y)} / act.dpi
		content = fmt.aprintf("pt(%.1f, %.1f)", points.x, points.y, allocator = allocator)
	case:
		// Fallback to pixel units for all other modes.
		content = fmt.aprintf("px(%d, %d)", act.size.x, act.size.y, allocator = allocator)
	}

	defer delete(content, allocator = allocator)

	c_content, err := strings.clone_to_cstring(content, allocator = allocator)
	if err != .None {
		return .Out_Of_Memory
	}

	defer delete(c_content, allocator = allocator)

	ok := native.unsafe_copy_value(c_content)
	if !ok {
		return .Not_Permitted
	} else {
		return .None
	}
}

@(require_results)
vision :: proc(act: Vision) -> error.Error {
	image := raylib.LoadImageFromTexture(act.texture)
	defer raylib.UnloadImage(image)

	unsafe_image := native.Unsafe_Image{image.data, uint(image.width), uint(image.height)}
	area := native.Unsafe_Area2D {
		f64(act.area.x),
		f64(act.area.y),
		f64(act.area.width),
		f64(act.area.height),
	}

	cropped: native.Unsafe_Capture
	if !native.unsafe_crop_image(unsafe_image, area, &cropped) {
		return .Invalid_Area
	}

	defer native.unsafe_free_capture(&cropped)

	region := native.Unsafe_Image{cropped.data, uint(cropped.width), uint(cropped.height)}
	is_barcode := act.mode == 1

	if !native.unsafe_copy_vision(region, is_barcode) {
		return .No_Text_Found
	} else {
		return .None
	}
}

@(require_results)
share :: proc(act: Share, allocator := context.allocator) -> error.Error {
	image := raylib.LoadImageFromTexture(act.texture)
	defer raylib.UnloadImage(image)

	unsafe_image := native.Unsafe_Image{image.data, uint(image.width), uint(image.height)}

	c_token, err := strings.clone_to_cstring(act.token, allocator = allocator)
	if err != .None {
		return .Out_Of_Memory
	}

	defer delete(c_token, allocator = allocator)

	ok := native.unsafe_share_image(unsafe_image, c_token) // This blocks application for a long time!
	if !ok {
		return .Failed_To_Upload
	} else {
		return .None
	}
}

@(require_results)
copy :: proc(act: Copy) -> error.Error {
	image := raylib.LoadImageFromTexture(act.texture)
	defer raylib.UnloadImage(image)

	unsafe_image := native.Unsafe_Image{image.data, uint(image.width), uint(image.height)}

	ok := native.unsafe_copy_image(unsafe_image)
	if !ok {
		return .Not_Permitted
	} else {
		return .None
	}
}

@(require_results)
save :: proc(act: Save, allocator := context.allocator) -> error.Error {
	image := raylib.LoadImageFromTexture(act.texture)
	defer raylib.UnloadImage(image)

	directory := fmt.aprintf("%s/%s", act.home, act.path, allocator = allocator)
	defer delete(directory, allocator = allocator)

	os.make_directory_all(directory) // Need to handle this properly

	current := time.now()

	year, month, day := time.year(current), time.month(current), time.day(current)
	hour, minute, second := time.clock_from_time(current)

	path := fmt.aprintf(
		"%s/SCR-%04d%02d%02d-%02d%02d%02d.%s",
		directory,
		year,
		month,
		day,
		hour,
		minute,
		second,
		act.format,
		allocator = allocator,
	)

	defer delete(path, allocator = allocator)

	c_path, allocate_err := strings.clone_to_cstring(path, allocator = allocator) // Is there a better way?
	if allocate_err != .None {
		return .Out_Of_Memory
	}

	defer delete(c_path, allocator = allocator)

	ok := raylib.ExportImage(image, c_path)
	if !ok {
		return .Failed_To_Write_File
	}

	if act.reveal {
		native.unsafe_navigate_box(c_path)
	}

	return .None
}

@(require_results)
gallery :: proc(act: Gallery, allocator := context.allocator) -> error.Error {
	image := raylib.LoadImageFromTexture(act.texture)
	defer raylib.UnloadImage(image)

	unsafe_image := native.Unsafe_Image{image.data, uint(image.width), uint(image.height)}

	ok := native.unsafe_save_image(unsafe_image)
	if !ok {
		return .Not_Permitted
	} else {
		return .None
	}
}

@(private = "file")
rgb_to_hsl :: proc(color: raylib.Color) -> (hue, saturation, lightness: f32) {
	r, g, b := f32(color.r) / 255.0, f32(color.g) / 255.0, f32(color.b) / 255.0
	color_max, color_min := max(r, g, b), min(r, g, b)

	lightness = (color_max + color_min) * 0.5

	if color_max == color_min {
		return
	}

	delta := color_max - color_min

	if lightness > 0.5 {
		saturation = delta / (2.0 - color_max - color_min)
	} else {
		saturation = delta / (color_max + color_min)
	}

	switch {
	case color_max == r:
		hue = (g - b) / delta
		if g < b {
			hue += 6.0
		}
	case color_max == g:
		hue = (b - r) / delta + 2.0
	case color_max == b:
		hue = (r - g) / delta + 4.0
	}

	hue *= 60.0
	return
}

@(private = "file")
rgb_to_cmyk :: proc(color: raylib.Color) -> (cyan, magenta, yellow, key: f32) {
	r, g, b := f32(color.r) / 255.0, f32(color.g) / 255.0, f32(color.b) / 255.0
	key = 1.0 - max(r, g, b)

	if key == 1.0 {
		return
	}

	cyan = (1.0 - r - key) / (1.0 - key)
	magenta = (1.0 - g - key) / (1.0 - key)
	yellow = (1.0 - b - key) / (1.0 - key)
	return
}
