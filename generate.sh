#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
mkdir -p profiles backgrounds

dark=$(jq -er '.dark["CYAN 1D"][0]' palette.json)
light=$(jq -er '.lite["CYAN 1L"][0]' palette.json)
ainalyze=$(jq -er '.lite["PURP 1L"][0]' palette.json)
consult=$(jq -er '.lite["BLUE 2L"][0]' palette.json)
evience=$(jq -er '.lite["TURQ 1L"][0]' palette.json)

set_fill() {
    local source=$1 color=$2
    # Only the palette-driven fill uses hex. Fixed black and white use names.
    local svg fill='fill="#[[:xdigit:]]{6}"'

    svg=$(<"$source")
    if [[ ! $color =~ ^[[:xdigit:]]{6}$ || ! $svg =~ $fill ]]; then
        echo "Expected a hex palette color and SVG fill for $source" >&2
        exit 1
    fi

    local old=${BASH_REMATCH[0]} new="fill=\"#$color\""
    if [[ $old != "$new" ]]; then
        printf '%s\n' "${svg/"$old"/"$new"}" > "$source"
    fi
}

generate_icon() {
    local name=$1 color=$2
    local source="icons/$name.svg"
    local tint=()
    set_fill "$source" "$color"

    # The lite and dark Evience variants keep their two SVG colors.
    if [[ $name != evience-* ]]; then
        tint=(-channel RGB -fill "#$color" -colorize 100 +channel)
    fi

    # Average 4 × 4 samples per pixel, preserving translucent details.
    magick -background none -size 1768x1768 "$source" \
        -bordercolor none -border 1 -trim +repage \
        -filter Box -resize 442x442 -gravity center -extent 442x442 \
        "${tint[@]}" \
        -channel A -fx 'round(255*a)/255' +channel \
        -background black -alpha background -background none \
        -depth 8 -strip -write "PNG32:icons/$name.png" \
        -extent 550x550 "PNG32:profiles/$name.png"
}

generate_icon enasis "$dark"
generate_icon harris "$dark"
generate_icon robert "$light"
generate_icon ainalyze "$ainalyze"
generate_icon consult "$consult"
generate_icon evience "$evience"

for theme in lite dark; do
    name="evience-$theme"
    generate_icon "$name" "$evience"

    # Keep the wordmark's original proportions and margins.
    set_fill "logos/$name.svg" "$evience"
    magick -background none -size 2520x624 "logos/$name.svg" \
        -filter Box -resize 630x156 -strip -depth 8 "PNG32:logos/$name.png"
done

# The last two swatches supply the artwork and canvas on each workspace.
rows=$(jq -er '
    .lite + .dark | to_entries[] |
    [(.key | ascii_downcase | gsub(" "; "")), .value[-2], .value[-1]] | @tsv
' palette.json)

declare -A ink paper
generate_background() {
    local name=$1 source=$2 color=$3

    magick -background none "$source" \
        -channel RGB -fill "#${ink[$color]}" -colorize 100 +channel \
        -background "#${paper[$color]}" -gravity center -extent 2000x1125 \
        -strip -depth 8 "PNG24:backgrounds/${name}_$color.png"
}

while read -r color foreground background; do
    ink[$color]=$foreground
    paper[$color]=$background
    generate_background enasis icons/enasis.png "$color"
done <<< "$rows"

generate_background ainalyze icons/ainalyze.png purp1d
generate_background ainalyze icons/ainalyze.png purp1l
generate_background evience icons/evience.png turq1d
generate_background evience icons/evience.png turq1l
generate_background consult icons/consult.png blue2l
generate_background robert icons/robert.png cyan1l
generate_background rawberth backgrounds/rawberth.svg mgta1l

# The numbered desktops use a smaller canvas and one 500px tile per digit.
digit=$(jq -er '.dark["PURP 1D"][-3]' palette.json)
for workspace in {1..6}; do
    offset=$(( (workspace - 1) * 500 ))
    magick icons/ainalyze.png -filter Box -resize 353x353 \
        -channel RGB -fill "#${ink[purp1d]}" -colorize 100 +channel \
        -background "#${paper[purp1d]}" -gravity center -extent 1591x845 \
        -gravity northwest \
        \( -background none backgrounds/numbers.svg -crop "500x500+$offset+0" +repage \
           -channel RGB -fill "#$digit" -colorize 100 +channel \
           -channel A -evaluate multiply 0.74 +channel \) \
        -geometry +1055+35 -composite -strip -depth 8 \
        "PNG24:backgrounds/ainalyze${workspace}_purp1d.png"
done
