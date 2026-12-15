extends GdUnitTestSuite
## The UI is real Godot content (scenes and a Theme) built through the editor; these tests keep it loadable and on the layout of GDD 14.1.

const SCENES := [
	"res://src/ui/components/card_view.tscn",
	"res://src/ui/components/hand_view.tscn",
	"res://src/ui/components/ice_tile.tscn",
	"res://src/ui/components/database_node.tscn",
	"res://src/ui/components/main_server_node.tscn",
	"res://src/ui/components/top_bar.tscn",
	"res://src/ui/components/left_panel.tscn",
	"res://src/ui/components/salvage_panel.tscn",
	"res://src/ui/components/preview_strip.tscn",
	"res://src/ui/components/button_stack.tscn",
	"res://src/ui/components/bottom_left.tscn",
	"res://src/ui/components/pay_scrape_prompt.tscn",
	"res://src/ui/components/game_tooltip.tscn",
	"res://src/ui/components/tip_source.tscn",
	"res://src/ui/screens/gameplay_screen.tscn",
	"res://art_preview/gameplay_pay_scrape.tscn",
	"res://art_preview/card_gallery.tscn",
	"res://art_preview/card_samples.tscn",
	"res://art_preview/card_modes.tscn",
	"res://art_preview/ui_kit.tscn",
	"res://art_preview/font_test.tscn",
]
const THEME := "res://src/ui/theme/netrun_theme.tres"


func test_every_ui_scene_loads_and_instantiates() -> void:
	for path in SCENES:
		var packed := load(path) as PackedScene
		assert_object(packed).override_failure_message("cannot load " + path).is_not_null()
		var node := packed.instantiate()
		assert_object(node).is_not_null()
		node.free()


func test_gameplay_screen_follows_the_gdd_layout() -> void:
	var screen := auto_free(load("res://src/ui/screens/gameplay_screen.tscn").instantiate()) as Control
	var rects := {
		"TopBar": Vector2(0, 0), "LeftPanel": Vector2(0, 38), "NodeZone": Vector2(104, 38), "SalvagePanel": Vector2(380, 38),
		"PreviewStrip": Vector2(104, 148), "Hand": Vector2(104, 174), "Buttons": Vector2(384, 178), "BottomLeft": Vector2(0, 172),
	}
	for node_name in rects:
		assert_vector((screen.get_node(node_name) as Control).position).is_equal(rects[node_name])
	assert_vector(screen.get_node("TopBar").size).is_equal(Vector2(480, 38))
	assert_vector(screen.get_node("Hand").size).is_equal(Vector2(276, 76))
	assert_vector(screen.get_node("Buttons/Column/Run").custom_minimum_size).is_equal(Vector2(92, 32))


func test_pay_scrape_prompt_is_200_by_92() -> void:
	var prompt := auto_free(load("res://src/ui/components/pay_scrape_prompt.tscn").instantiate()) as Control
	assert_vector(prompt.size).is_equal(Vector2(200, 92))
	var anim := prompt.get_node("AnimationPlayer") as AnimationPlayer
	assert_bool(anim.has_animation(&"open")).is_true()


func test_hand_is_overlapped_at_a_32_px_step_with_a_three_px_arc() -> void:
	var hand := auto_free(load("res://src/ui/components/hand_view.tscn").instantiate()) as HandView
	add_child(hand)
	hand.layout()
	var cards := hand.get_children().filter(func(c): return c is CardView)
	assert_int(cards.size()).is_equal(8)
	for i in cards.size():
		assert_float(cards[i].position.x).is_equal(i * 32.0)
	assert_float(cards[0].position.y).is_equal(11.0)
	assert_float(cards[3].position.y).is_equal(8.0)
	hand.queue_free()


func test_card_view_picks_the_right_cell_and_shadows_only_rare_specials() -> void:
	var card := auto_free(load("res://src/ui/components/card_view.tscn").instantiate()) as CardView
	add_child(card)
	card.rank_index = 12
	card.suit_index = 3
	var region := (card.get_node("Face") as TextureRect).texture as AtlasTexture
	assert_vector(region.region.position).is_equal(Vector2(12 * 48, 3 * 68))
	assert_bool(card.get_node("Shadow").visible).is_false()
	card.kind = CardView.Kind.SPECIAL
	card.special_index = 9
	assert_bool(card.get_node("Shadow").visible).is_true()
	card.special_index = 2
	assert_bool(card.get_node("Shadow").visible).is_false()
	card.mini = true
	assert_vector(card.size).is_equal(Vector2(32, 45))
	card.queue_free()


func test_theme_uses_only_palette_colors_and_pixel_fonts() -> void:
	var theme := load(THEME) as Theme
	assert_object(theme).is_not_null()
	var palette := Palette.ALL
	for type_name in theme.get_color_type_list():
		for color_name in theme.get_color_list(type_name):
			var c := theme.get_color(color_name, type_name)
			assert_bool(palette.has(c)).override_failure_message("%s/%s is off palette" % [type_name, color_name]).is_true()
	assert_str(String(theme.get_type_variation_base(&"ButtonLime"))).is_equal("Button")
	assert_str(theme.default_font.resource_path).is_equal("res://assets/fonts/galmuri9.ttf")
	assert_int(theme.default_font_size).is_equal(10)
	assert_int(Palette.ALL.size()).is_equal(17)
