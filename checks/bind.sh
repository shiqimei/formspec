demo_sources() {
    for part in baseline requirements challenge; do
        if test -f "$1/$part.spec"; then printf '%s\n' "$1/$part.spec"; fi
    done
}

bind_obligation() {
    printf 'pub mod %sLink\n' "$3" >> "$1/Lib.antt"
    {
        printf 'use %s.%sProof as Proof\nuse Preservation.Review as Review\n' "$2" "$3"
        printf 'from std.Path use refl\n\n'
        printf 'pub obligation : Review.Matches Proof.source Review.%s "%s"\nobligation = refl\n' "$4" "$5"
    } > "$1/${3}Link.antt"
}

bind_input() {
    directory=$1; library=$2; unit=$3; operation=$4; shift 4
    case "$operation" in
        --emit-contract) general=true; booleans=true;;
        --emit-antt) general=false; booleans='true, false';;
        *) exit 1;;
    esac
    printf 'pub mod %s\npub mod %sProof\npub mod %sInput\n' "$unit" "$unit" "$unit" >> "$directory/Lib.antt"
    {
        printf 'use %s.%sProof as Proof\n' "$library" "$unit"
        printf 'use Preservation.Source as Source\nuse Preservation.Evidence as Evidence\nuse Preservation.Compiler as Compiler\n'
        printf 'from std.Bool use %s\nfrom std.Path use refl, ◌≡◌\n\n' "$booleans"
        printf 'pub certificate : (Source.originals Proof.source Source.no_files ≡ '
        closing=; selection=; choices=; end_choices=
        while test "$#" -gt 0; do
            case "$1" in
                --case) shift; selection=$1;;
                --assume) shift; choices="$choices(Evidence.key \"$1\" "; end_choices=")$end_choices";;
                --language) shift;;
                *) printf '(Source.document "'
                   LC_ALL=C sed -z 's/\\/\\\\/g;s/"/\\"/g;s/\n/\\n/g;s/\r/\\r/g;s/\t/\\t/g' "$1" || return 1
                   printf '" '; closing=")$closing";;
            esac; shift
        done
        printf 'Source.no_files%s) ×\n    (Proof.chosen ≡ "%s") ×\n' "$closing" "$selection"
        printf '    (Proof.assumptions ≡ %sEvidence.none%s) ×\n' "$choices" "$end_choices"
        printf '    (Compiler.requested Proof.source %s Proof.chosen Proof.artifact ≡ true) ×\n' "$general"
        printf '    Compiler.Preserves Proof.source Proof.chosen Proof.assumptions Proof.artifact\n'
        printf 'certificate = (refl, refl, refl, refl, Proof.preservation)\n'
    } > "$directory/${unit}Input.antt"
}
