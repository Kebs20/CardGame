extends ProgressBar
var frame: StyleBoxTexture
var fill_art: Texture2D
func _ready() -> void:
 frame=PixelUI.bar()
 var source: Image=load("res://Game/UI/TinySwords/Bars/BigBar_Fill.png").get_image()
 if source.is_compressed():source.decompress()
 fill_art=ImageTexture.create_from_image(source.get_region(source.get_used_rect()))
 add_theme_stylebox_override("background",StyleBoxEmpty.new())
 add_theme_stylebox_override("fill",StyleBoxEmpty.new())
 value_changed.connect(func(_value):queue_redraw())
 resized.connect(queue_redraw)
func inner_rect() -> Rect2:
 var inset:=Vector2(minf(9,size.x*.5),minf(9,size.y*.5))
 return Rect2(inset,(size-inset*2.).max(Vector2.ZERO))
func _draw() -> void:
 if frame==null or fill_art==null:return
 frame.draw(get_canvas_item(),Rect2(Vector2.ZERO,size))
 var inside:=inner_rect()
 var ratio:=clampf((value-min_value)/maxf(.001,max_value-min_value),0.,1.)
 if ratio>0.0 and inside.has_area():
  draw_texture_rect_region(fill_art,Rect2(inside.position,Vector2(inside.size.x*ratio,inside.size.y)),Rect2(0,0,fill_art.get_width()*ratio,fill_art.get_height()))
