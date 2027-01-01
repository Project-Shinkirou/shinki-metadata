-- Preserve user-supplied config.toml, or write the reviewed keyless layout config.
local DEFAULTS = {
    ["eden"] = [==[
canvas = [
    1024,
    640,
]
version = 1

[settings]
audio_tests = [
    "musica:/sys/BGMtest.wav",
    "musica:/sys/VOICEtest.wav",
    "musica:/sys/SEtest.wav",
]
background = "musica:/sys/configBase.png"
checkmark = "musica:/sys/checkmark.png"
hover = "musica:/sys/circle.png"
knob = "musica:/sys/knob.png"
other_voice = "etc"

[[settings.buttons]]
check_at = [
    133,
    537,
]
rect = [
    135,
    540,
    100,
    26,
]

[settings.buttons.action]
preferred_play_mode = "auto"

[[settings.buttons]]
check_at = [
    133,
    572,
]
rect = [
    135,
    568,
    100,
    38,
]

[settings.buttons.action]
preferred_play_mode = "skip"

[[settings.buttons]]
check_at = [
    412,
    70,
]
rect = [
    414,
    75,
    225,
    28,
]

[settings.buttons.action]
fullscreen = true

[[settings.buttons]]
check_at = [
    412,
    114,
]
rect = [
    414,
    117,
    225,
    25,
]

[settings.buttons.action]
fullscreen = false

[[settings.buttons]]
action = "toggle_show_cg_in_skip"
check_at = [
    412,
    199,
]
rect = [
    414,
    197,
    226,
    42,
]

[[settings.buttons]]
action = "toggle_screen_effect"
check_at = [
    412,
    242,
]
rect = [
    414,
    243,
    226,
    26,
]

[[settings.buttons]]
action = "toggle_text_shadow"
check_at = [
    412,
    286,
]
rect = [
    414,
    287,
    226,
    29,
]

[[settings.buttons]]
action = "toggle_animation"
check_at = [
    412,
    327,
]
rect = [
    414,
    329,
    226,
    29,
]

[[settings.buttons]]
action = "toggle_backlog_voice_playback"
check_at = [
    412,
    415,
]
rect = [
    414,
    417,
    226,
    28,
]

[[settings.buttons]]
action = "toggle_stop_voice_at_next_message"
check_at = [
    412,
    470,
]
rect = [
    414,
    465,
    226,
    43,
]

[[settings.buttons]]
action = "toggle_progress_in_background"
check_at = [
    412,
    563,
]
rect = [
    414,
    562,
    226,
    35,
]

[[settings.buttons]]
action = "toggle_bgm_mute"
check_at = [
    777,
    67,
]
rect = [
    780,
    69,
    52,
    24,
]

[[settings.buttons]]
action = "toggle_voice_mute"
check_at = [
    777,
    142,
]
rect = [
    780,
    143,
    52,
    24,
]

[[settings.buttons]]
action = "toggle_se_mute"
check_at = [
    777,
    216,
]
rect = [
    780,
    218,
    52,
    24,
]

[[settings.buttons]]
action = "font_previous"
rect = [
    335,
    435,
    34,
    32,
]

[[settings.buttons]]
action = "font_next"
rect = [
    335,
    467,
    34,
    28,
]

[[settings.buttons]]
rect = [
    834,
    69,
    47,
    24,
]

[settings.buttons.action]
test_audio = "bgm"

[[settings.buttons]]
rect = [
    834,
    143,
    47,
    24,
]

[settings.buttons.action]
test_audio = "voice"

[[settings.buttons]]
rect = [
    834,
    218,
    47,
    24,
]

[settings.buttons.action]
test_audio = "se"

[[settings.buttons]]
action = "apply"
hover_at = [
    677,
    530,
]
rect = [
    685,
    545,
    64,
    64,
]

[[settings.buttons]]
action = "cancel"
hover_at = [
    799,
    530,
]
rect = [
    780,
    545,
    113,
    64,
]

[settings.font]
label_at = [
    121,
    366,
]

[[settings.sliders]]
rect = [
    134,
    106,
    221,
    31,
]
setting = "message_speed_unread"
track = [
    144,
    344,
    121,
]

[[settings.sliders]]
rect = [
    134,
    181,
    221,
    31,
]
setting = "message_speed_read"
track = [
    144,
    344,
    196,
]

[[settings.sliders]]
rect = [
    134,
    255,
    221,
    31,
]
setting = "message_speed_auto_play"
track = [
    144,
    344,
    270,
]

[[settings.sliders]]
rect = [
    669,
    102,
    221,
    31,
]
setting = "bgm_volume"
track = [
    679,
    879,
    117,
]

[[settings.sliders]]
rect = [
    669,
    176,
    221,
    31,
]
setting = "voice_volume"
track = [
    679,
    879,
    191,
]

[[settings.sliders]]
rect = [
    669,
    251,
    221,
    31,
]
setting = "se_volume"
track = [
    679,
    879,
    266,
]

[[settings.voices]]
check_at = [
    668,
    379,
]
key = "sio"
rect = [
    671,
    379,
    118,
    36,
]

[[settings.voices]]
check_at = [
    668,
    417,
]
key = "eri"
rect = [
    671,
    417,
    118,
    36,
]

[[settings.voices]]
check_at = [
    668,
    455,
]
key = "rav"
rect = [
    671,
    455,
    118,
    36,
]

[[settings.voices]]
check_at = [
    668,
    493,
]
key = "nat"
rect = [
    671,
    493,
    118,
    36,
]

[[settings.voices]]
check_at = [
    789,
    379,
]
key = "ryo"
rect = [
    792,
    379,
    118,
    36,
]

[[settings.voices]]
check_at = [
    789,
    417,
]
key = "ina"
rect = [
    792,
    417,
    118,
    36,
]

[[settings.voices]]
check_at = [
    789,
    455,
]
key = "may"
rect = [
    792,
    455,
    118,
    36,
]

[[settings.voices]]
check_at = [
    789,
    493,
]
key = "etc"
rect = [
    792,
    493,
    118,
    36,
]
]==],
    ["ef-first"] = [==[
canvas = [
    800,
    600,
]
compact_save_pages = true
version = 1

[settings]
audio_tests = [
    "musica:/sys/BGMtest.wav",
    "musica:/sys/VOICEtest.wav",
    "musica:/sys/SEtest.wav",
]
background = "musica:/sys/configBase.png"
checkmark = "musica:/sys/checkmark.png"
default_alternate_script = true
eye_sequences = [
    2,
    3,
]
hover = "musica:/sys/circle.png"
knob = "musica:/sys/knob.png"
other_voice = "etc"

[[settings.buttons]]
check_at = [
    28,
    521,
]
rect = [
    30,
    524,
    100,
    26,
]

[settings.buttons.action]
preferred_play_mode = "auto"

[[settings.buttons]]
check_at = [
    28,
    556,
]
rect = [
    30,
    552,
    100,
    38,
]

[settings.buttons.action]
preferred_play_mode = "skip"

[[settings.buttons]]
check_at = [
    307,
    54,
]
rect = [
    309,
    59,
    225,
    28,
]

[settings.buttons.action]
fullscreen = true

[[settings.buttons]]
check_at = [
    307,
    98,
]
rect = [
    309,
    101,
    225,
    25,
]

[settings.buttons.action]
fullscreen = false

[[settings.buttons]]
action = "toggle_show_cg_in_skip"
check_at = [
    307,
    183,
]
rect = [
    309,
    181,
    226,
    42,
]

[[settings.buttons]]
action = "toggle_screen_effect"
check_at = [
    307,
    226,
]
rect = [
    309,
    227,
    226,
    26,
]

[[settings.buttons]]
action = "toggle_text_shadow"
check_at = [
    307,
    270,
]
rect = [
    309,
    271,
    226,
    29,
]

[[settings.buttons]]
action = "toggle_animation"
check_at = [
    307,
    311,
]
rect = [
    309,
    313,
    226,
    29,
]

[[settings.buttons]]
action = "toggle_backlog_voice_playback"
check_at = [
    307,
    399,
]
rect = [
    309,
    401,
    226,
    28,
]

[[settings.buttons]]
action = "toggle_stop_voice_at_next_message"
check_at = [
    307,
    454,
]
rect = [
    309,
    449,
    226,
    43,
]

[[settings.buttons]]
action = "toggle_progress_in_background"
check_at = [
    307,
    547,
]
rect = [
    309,
    546,
    226,
    35,
]

[[settings.buttons]]
action = "toggle_bgm_mute"
check_at = [
    672,
    51,
]
rect = [
    675,
    53,
    52,
    24,
]

[[settings.buttons]]
action = "toggle_voice_mute"
check_at = [
    672,
    126,
]
rect = [
    675,
    127,
    52,
    24,
]

[[settings.buttons]]
action = "toggle_se_mute"
check_at = [
    672,
    200,
]
rect = [
    675,
    202,
    52,
    24,
]

[[settings.buttons]]
check_at = [
    142,
    521,
]
rect = [
    144,
    521,
    140,
    30,
]

[settings.buttons.action]
script_variant = false

[[settings.buttons]]
check_at = [
    142,
    556,
]
rect = [
    144,
    551,
    140,
    39,
]

[settings.buttons.action]
script_variant = true

[[settings.buttons]]
action = "font_previous"
rect = [
    230,
    419,
    34,
    32,
]

[[settings.buttons]]
action = "font_next"
rect = [
    230,
    451,
    34,
    28,
]

[[settings.buttons]]
rect = [
    729,
    53,
    47,
    24,
]

[settings.buttons.action]
test_audio = "bgm"

[[settings.buttons]]
rect = [
    729,
    127,
    47,
    24,
]

[settings.buttons.action]
test_audio = "voice"

[[settings.buttons]]
rect = [
    729,
    202,
    47,
    24,
]

[settings.buttons.action]
test_audio = "se"

[[settings.buttons]]
action = "apply"
hover_at = [
    572,
    514,
]
rect = [
    580,
    529,
    64,
    64,
]

[[settings.buttons]]
action = "cancel"
hover_at = [
    694,
    514,
]
rect = [
    675,
    529,
    113,
    64,
]

[[settings.buttons]]
action = "open_font_list"
rect = [
    265,
    449,
    24,
    32,
]

[settings.font]
label_at = [
    16,
    350,
]

[settings.font.popup]
at = [
    292,
    320,
]
background = "musica:/sys/fontSelectDialog.png"
hover = "musica:/sys/fontSelectDialogOver.png"

[[settings.sliders]]
rect = [
    29,
    90,
    221,
    31,
]
setting = "message_speed_unread"
track = [
    39,
    239,
    105,
]

[[settings.sliders]]
rect = [
    29,
    165,
    221,
    31,
]
setting = "message_speed_read"
track = [
    39,
    239,
    180,
]

[[settings.sliders]]
rect = [
    29,
    239,
    221,
    31,
]
setting = "message_speed_auto_play"
track = [
    39,
    239,
    254,
]

[[settings.sliders]]
rect = [
    564,
    86,
    221,
    31,
]
setting = "bgm_volume"
track = [
    574,
    774,
    101,
]

[[settings.sliders]]
rect = [
    564,
    160,
    221,
    31,
]
setting = "voice_volume"
track = [
    574,
    774,
    175,
]

[[settings.sliders]]
rect = [
    564,
    235,
    221,
    31,
]
setting = "se_volume"
track = [
    574,
    774,
    250,
]

[[settings.voices]]
check_at = [
    563,
    363,
]
key = "miy"
rect = [
    566,
    363,
    119,
    36,
]

[[settings.voices]]
check_at = [
    563,
    401,
]
key = "kei"
rect = [
    566,
    401,
    119,
    36,
]

[[settings.voices]]
check_at = [
    563,
    439,
]
key = "mid"
rect = [
    566,
    439,
    119,
    36,
]

[[settings.voices]]
check_at = [
    684,
    363,
]
key = "yuk"
rect = [
    687,
    363,
    113,
    36,
]

[[settings.voices]]
check_at = [
    684,
    401,
]
key = "hir"
rect = [
    687,
    401,
    113,
    36,
]

[[settings.voices]]
check_at = [
    684,
    439,
]
key = "kyo"
rect = [
    687,
    439,
    113,
    36,
]

[[settings.voices]]
check_at = [
    563,
    477,
]
key = "etc"
rect = [
    566,
    477,
    119,
    36,
]

[[titles]]
background = "musica:/sys/topmenu.png"
hover = "musica:/sys/topmenuOver.png"

[[titles.buttons]]
action = "new_game"
rect = [
    680,
    43,
    120,
    28,
]

[[titles.buttons]]
action = "load"
rect = [
    680,
    71,
    120,
    31,
]

[[titles.buttons]]
action = "config"
rect = [
    680,
    102,
    120,
    30,
]

[[titles.buttons]]
action = "exit"
rect = [
    680,
    157,
    120,
    29,
]

[[titles]]
background = "musica:/sys/topmenu2.png"
hover = "musica:/sys/topmenu2Over.png"
native_progress_flag = "ef_clear"

[[titles.buttons]]
action = "new_game"
rect = [
    680,
    43,
    120,
    28,
]

[[titles.buttons]]
action = "load"
rect = [
    680,
    71,
    120,
    31,
]

[[titles.buttons]]
action = "config"
rect = [
    680,
    102,
    120,
    30,
]

[[titles.buttons]]
action = "memories"
rect = [
    680,
    132,
    120,
    25,
]

[[titles.buttons]]
action = "exit"
rect = [
    680,
    157,
    120,
    29,
]
]==],
    ["ef-latter"] = [==[
canvas = [
    800,
    600,
]
compact_save_pages = true
version = 1

[settings]
audio_tests = [
    "musica:/sys/BGMtest.wav",
    "musica:/sys/VOICEtest.wav",
    "musica:/sys/SEtest.wav",
]
background = "musica:/sys/configBase.png"
checkmark = "musica:/sys/checkmark.png"
default_alternate_script = true
eye_sequences = [
    2,
    3,
]
hover = "musica:/sys/circle.png"
knob = "musica:/sys/knob.png"
other_voice = "etc"

[[settings.buttons]]
check_at = [
    28,
    521,
]
rect = [
    30,
    524,
    100,
    26,
]

[settings.buttons.action]
preferred_play_mode = "auto"

[[settings.buttons]]
check_at = [
    28,
    556,
]
rect = [
    30,
    552,
    100,
    38,
]

[settings.buttons.action]
preferred_play_mode = "skip"

[[settings.buttons]]
check_at = [
    307,
    54,
]
rect = [
    309,
    59,
    225,
    28,
]

[settings.buttons.action]
fullscreen = true

[[settings.buttons]]
check_at = [
    307,
    98,
]
rect = [
    309,
    101,
    225,
    25,
]

[settings.buttons.action]
fullscreen = false

[[settings.buttons]]
action = "toggle_show_cg_in_skip"
check_at = [
    307,
    183,
]
rect = [
    309,
    181,
    226,
    42,
]

[[settings.buttons]]
action = "toggle_screen_effect"
check_at = [
    307,
    226,
]
rect = [
    309,
    227,
    226,
    26,
]

[[settings.buttons]]
action = "toggle_text_shadow"
check_at = [
    307,
    270,
]
rect = [
    309,
    271,
    226,
    29,
]

[[settings.buttons]]
action = "toggle_animation"
check_at = [
    307,
    311,
]
rect = [
    309,
    313,
    226,
    29,
]

[[settings.buttons]]
action = "toggle_backlog_voice_playback"
check_at = [
    307,
    399,
]
rect = [
    309,
    401,
    226,
    28,
]

[[settings.buttons]]
action = "toggle_stop_voice_at_next_message"
check_at = [
    307,
    454,
]
rect = [
    309,
    449,
    226,
    43,
]

[[settings.buttons]]
action = "toggle_progress_in_background"
check_at = [
    307,
    547,
]
rect = [
    309,
    546,
    226,
    35,
]

[[settings.buttons]]
action = "toggle_bgm_mute"
check_at = [
    672,
    51,
]
rect = [
    675,
    53,
    52,
    24,
]

[[settings.buttons]]
action = "toggle_voice_mute"
check_at = [
    672,
    126,
]
rect = [
    675,
    127,
    52,
    24,
]

[[settings.buttons]]
action = "toggle_se_mute"
check_at = [
    672,
    200,
]
rect = [
    675,
    202,
    52,
    24,
]

[[settings.buttons]]
check_at = [
    142,
    521,
]
rect = [
    144,
    521,
    140,
    30,
]

[settings.buttons.action]
script_variant = false

[[settings.buttons]]
check_at = [
    142,
    556,
]
rect = [
    144,
    551,
    140,
    39,
]

[settings.buttons.action]
script_variant = true

[[settings.buttons]]
action = "font_previous"
rect = [
    230,
    419,
    34,
    32,
]

[[settings.buttons]]
action = "font_next"
rect = [
    230,
    451,
    34,
    28,
]

[[settings.buttons]]
rect = [
    729,
    53,
    47,
    24,
]

[settings.buttons.action]
test_audio = "bgm"

[[settings.buttons]]
rect = [
    729,
    127,
    47,
    24,
]

[settings.buttons.action]
test_audio = "voice"

[[settings.buttons]]
rect = [
    729,
    202,
    47,
    24,
]

[settings.buttons.action]
test_audio = "se"

[[settings.buttons]]
action = "apply"
hover_at = [
    572,
    541,
]
rect = [
    580,
    529,
    64,
    64,
]

[[settings.buttons]]
action = "cancel"
hover_at = [
    694,
    541,
]
rect = [
    675,
    529,
    113,
    64,
]

[[settings.buttons]]
action = "open_font_list"
rect = [
    265,
    449,
    24,
    32,
]

[settings.font]
label_at = [
    16,
    350,
]

[settings.font.popup]
at = [
    292,
    320,
]
background = "musica:/sys/fontSelectDialog.png"
hover = "musica:/sys/fontSelectDialogOver.png"

[[settings.sliders]]
rect = [
    29,
    90,
    221,
    31,
]
setting = "message_speed_unread"
track = [
    39,
    239,
    105,
]

[[settings.sliders]]
rect = [
    29,
    165,
    221,
    31,
]
setting = "message_speed_read"
track = [
    39,
    239,
    180,
]

[[settings.sliders]]
rect = [
    29,
    239,
    221,
    31,
]
setting = "message_speed_auto_play"
track = [
    39,
    239,
    254,
]

[[settings.sliders]]
rect = [
    564,
    86,
    221,
    31,
]
setting = "bgm_volume"
track = [
    574,
    774,
    101,
]

[[settings.sliders]]
rect = [
    564,
    160,
    221,
    31,
]
setting = "voice_volume"
track = [
    574,
    774,
    175,
]

[[settings.sliders]]
rect = [
    564,
    235,
    221,
    31,
]
setting = "se_volume"
track = [
    574,
    774,
    250,
]

[[settings.voices]]
check_at = [
    563,
    363,
]
key = "chi"
rect = [
    566,
    363,
    119,
    36,
]

[[settings.voices]]
check_at = [
    684,
    363,
]
key = "ren"
rect = [
    687,
    363,
    113,
    36,
]

[[settings.voices]]
check_at = [
    563,
    401,
]
key = "mid"
rect = [
    566,
    401,
    119,
    36,
]

[[settings.voices]]
check_at = [
    684,
    401,
]
key = "kuz"
rect = [
    687,
    401,
    113,
    36,
]

[[settings.voices]]
check_at = [
    563,
    439,
]
key = "yuk"
rect = [
    566,
    439,
    119,
    36,
]

[[settings.voices]]
check_at = [
    684,
    439,
]
key = "him"
rect = [
    687,
    439,
    113,
    36,
]

[[settings.voices]]
check_at = [
    563,
    477,
]
key = "sum"
rect = [
    566,
    477,
    119,
    36,
]

[[settings.voices]]
check_at = [
    684,
    477,
]
key = "ama"
rect = [
    687,
    477,
    113,
    36,
]

[[settings.voices]]
check_at = [
    563,
    515,
]
key = "nag"
rect = [
    566,
    515,
    119,
    36,
]

[[settings.voices]]
check_at = [
    684,
    515,
]
key = "etc"
rect = [
    687,
    515,
    113,
    36,
]

[[titles]]
background = "musica:/sys/title0.png"
hover = "musica:/sys/title0Over.png"

[[titles.buttons]]
action = "new_game"
rect = [
    668,
    43,
    132,
    28,
]

[[titles.buttons]]
action = "load"
rect = [
    668,
    71,
    132,
    31,
]

[[titles.buttons]]
action = "config"
rect = [
    668,
    102,
    132,
    30,
]

[[titles.buttons]]
action = "exit"
rect = [
    668,
    157,
    132,
    29,
]

[[titles]]
background = "musica:/sys/title1.png"
hover = "musica:/sys/title1Over.png"
native_progress_flag = "pre001"

[[titles.buttons]]
action = "new_game"
rect = [
    668,
    43,
    132,
    28,
]

[[titles.buttons]]
action = "load"
rect = [
    668,
    71,
    132,
    31,
]

[[titles.buttons]]
action = "config"
rect = [
    668,
    102,
    132,
    30,
]

[[titles.buttons]]
action = "exit"
rect = [
    668,
    157,
    132,
    29,
]

[[titles]]
background = "musica:/sys/title2.png"
hover = "musica:/sys/title2Over.png"
native_progress_flag = "ef_321_01"

[[titles.buttons]]
action = "new_game"
rect = [
    668,
    43,
    132,
    28,
]

[[titles.buttons]]
action = "load"
rect = [
    668,
    71,
    132,
    31,
]

[[titles.buttons]]
action = "config"
rect = [
    668,
    102,
    132,
    30,
]

[[titles.buttons]]
action = "exit"
rect = [
    668,
    157,
    132,
    29,
]

[[titles]]
background = "musica:/sys/title3.png"
hover = "musica:/sys/title3Over.png"
native_progress_flag = "ef_415_01"

[[titles.buttons]]
action = "new_game"
rect = [
    668,
    43,
    132,
    28,
]

[[titles.buttons]]
action = "load"
rect = [
    668,
    71,
    132,
    31,
]

[[titles.buttons]]
action = "config"
rect = [
    668,
    102,
    132,
    30,
]

[[titles.buttons]]
action = "exit"
rect = [
    668,
    157,
    132,
    29,
]

[[titles]]
background = "musica:/sys/title4.png"
hover = "musica:/sys/title4Over.png"
native_progress_flag = "ef_609_01"

[[titles.buttons]]
action = "new_game"
rect = [
    668,
    43,
    132,
    28,
]

[[titles.buttons]]
action = "load"
rect = [
    668,
    71,
    132,
    31,
]

[[titles.buttons]]
action = "config"
rect = [
    668,
    102,
    132,
    30,
]

[[titles.buttons]]
action = "exit"
rect = [
    668,
    157,
    132,
    29,
]

[[titles]]
background = "musica:/sys/title5.png"
hover = "musica:/sys/title5Over.png"
native_progress_flag = "ef_800_01"

[[titles.buttons]]
action = "new_game"
rect = [
    668,
    43,
    132,
    28,
]

[[titles.buttons]]
action = "load"
rect = [
    668,
    71,
    132,
    31,
]

[[titles.buttons]]
action = "config"
rect = [
    668,
    102,
    132,
    30,
]

[[titles.buttons]]
action = "memories"
rect = [
    668,
    132,
    132,
    25,
]

[[titles.buttons]]
action = "exit"
rect = [
    668,
    157,
    132,
    29,
]
]==],
    ["yorino"] = [==[
canvas = [
    1280,
    720,
]
version = 1

[settings]
audio_tests = [
    "musica:/sys/config/testBGM.wav",
    "musica:/sys/config/testVOICE.wav",
    "musica:/sys/config/testSE.wav",
]
background = "musica:/sys/config/configBase.png"
checkmark = "musica:/sys/config/checkbox.png"
knob = "musica:/sys/config/knob.png"
other_voice = "etc"

[[settings.buttons]]
action = "font_previous"
rect = [
    211,
    242,
    36,
    38,
]

[[settings.buttons]]
action = "font_next"
rect = [
    211,
    307,
    36,
    38,
]

[[settings.buttons]]
check_at = [
    269,
    389,
]
rect = [
    259,
    379,
    97,
    31,
]

[settings.buttons.action]
preferred_play_mode = "auto"

[[settings.buttons]]
check_at = [
    379,
    389,
]
rect = [
    366,
    379,
    114,
    31,
]

[settings.buttons.action]
preferred_play_mode = "skip"

[[settings.buttons]]
check_at = [
    269,
    516,
]
rect = [
    260,
    503,
    95,
    38,
]

[settings.buttons.action]
fullscreen = false

[[settings.buttons]]
check_at = [
    387,
    516,
]
rect = [
    376,
    503,
    104,
    38,
]

[settings.buttons.action]
fullscreen = true

[[settings.buttons]]
action = "toggle_screen_effect"
check_at = [
    269,
    619,
]
rect = [
    259,
    607,
    221,
    31,
]

[[settings.buttons]]
action = "toggle_text_shadow"
check_at = [
    269,
    651,
]
rect = [
    259,
    638,
    221,
    30,
]

[[settings.buttons]]
action = "toggle_animation"
check_at = [
    269,
    684,
]
rect = [
    259,
    668,
    221,
    41,
]

[[settings.buttons]]
action = "toggle_stop_voice_at_next_message"
check_at = [
    934,
    614,
]
rect = [
    921,
    601,
    311,
    47,
]

[[settings.buttons]]
action = "toggle_progress_in_background"
check_at = [
    934,
    665,
]
rect = [
    921,
    651,
    311,
    52,
]

[[settings.buttons]]
rect = [
    910,
    102,
    44,
    39,
]

[settings.buttons.action]
test_audio = "bgm"

[[settings.buttons]]
rect = [
    910,
    141,
    44,
    40,
]

[settings.buttons.action]
test_audio = "voice"

[[settings.buttons]]
rect = [
    910,
    181,
    44,
    42,
]

[settings.buttons.action]
test_audio = "se"

[[settings.buttons]]
action = "apply"
hover_asset = "musica:/sys/config/buttonOK.png"
hover_at = [
    565,
    358,
]
rect = [
    548,
    342,
    170,
    139,
]

[[settings.buttons]]
action = "cancel"
hover_asset = "musica:/sys/config/buttonCancel.png"
hover_at = [
    565,
    503,
]
rect = [
    550,
    494,
    171,
    58,
]

[settings.font]
label_at = [
    254,
    254,
]

[[settings.sliders]]
rect = [
    242,
    108,
    239,
    31,
]
setting = "message_speed_unread"
track = [
    252,
    470,
    123,
]

[[settings.sliders]]
rect = [
    242,
    146,
    239,
    31,
]
setting = "message_speed_read"
track = [
    252,
    470,
    161,
]

[[settings.sliders]]
rect = [
    242,
    183,
    239,
    31,
]
setting = "message_speed_auto_play"
track = [
    252,
    470,
    198,
]

[[settings.sliders]]
rect = [
    993,
    108,
    239,
    31,
]
setting = "bgm_volume"
track = [
    1003,
    1221,
    123,
]

[[settings.sliders]]
rect = [
    993,
    146,
    239,
    31,
]
setting = "voice_volume"
track = [
    1003,
    1221,
    161,
]

[[settings.sliders]]
rect = [
    993,
    183,
    239,
    31,
]
setting = "se_volume"
track = [
    1003,
    1221,
    198,
]

[[settings.voices]]
check_at = [
    933,
    280,
]
key = "tow"
rect = [
    927,
    267,
    150,
    32,
]

[[settings.voices]]
check_at = [
    933,
    312,
]
key = "myr"
rect = [
    927,
    299,
    150,
    32,
]

[[settings.voices]]
check_at = [
    933,
    344,
]
key = "har"
rect = [
    927,
    331,
    150,
    32,
]

[[settings.voices]]
check_at = [
    933,
    376,
]
key = "etc"
rect = [
    927,
    363,
    150,
    32,
]

[[settings.voices]]
check_at = [
    1091,
    280,
]
key = "mak"
rect = [
    1085,
    267,
    150,
    32,
]

[[settings.voices]]
check_at = [
    1091,
    312,
]
key = "siz"
rect = [
    1085,
    299,
    150,
    32,
]

[[settings.voices]]
check_at = [
    1091,
    344,
]
key = "sot"
rect = [
    1085,
    331,
    150,
    32,
]
]==],
    ["mashiroiro"] = [==[
canvas = [
    800,
    600,
]
entry_script = "Scenario.sc"
version = 1
]==],
}

return function(ctx, preset)
    if ctx.exists("source", "config.toml") then
        ctx.copy("source", "config.toml", "config.toml")
        return
    end
    local content = preset and DEFAULTS[preset] or nil
    if content then
        local out = ctx.create("config.toml")
        out:write(0, buffer.fromstring(content))
        out:close()
    end
end
