"""Keep only type and initial dimensions shared with Alacritty."""
from pathlib import Path
import tomllib

source = Path(__file__).resolve().parents[1] / 'alacritty/alacritty.toml'
with source.open('rb') as f:
    settings = tomllib.load(f)
font = settings['font']
print('font_family', font['normal']['family'])
print('font_size', font['size'])
for axis, unit in [('width', 'columns'), ('height', 'lines')]:
    print('initial_window_' + axis, str(settings['window']['dimensions'][unit]) + 'c')
