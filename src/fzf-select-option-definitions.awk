function has_description_below(line, indent,    next_line) {
    next_line = line + 1
    while (next_line <= line + 3 && help_line[next_line] ~ /^[[:space:]]*$/) next_line++
    return match(help_line[next_line], /[^[:space:]]/) > indent + 1
}

function scan_header(line,    text, indent, column, name, score) {
    text = help_line[line]
    sub(/^[[:space:]]*/, "", text)
    indent = length(help_line[line]) - length(text)

    # Read complete names from the start of the line and after alias separators.
    # A colon can be a short option itself (-:) or end a name (--help:).
    while (match(text, /^(-|‐)(:|[^[:space:],\/|=<:[]+)/)) {
        column = length(help_line[line]) - length(text) + 1
        name = substr(text, 1, RLENGTH)
        text = substr(text, RLENGTH + 1)
        score = (column == indent + 1) ? 1 : 2

        # Skip the argument before looking for a description or another alias.
        if (sub(/^(\[[^]]*\]|=[^[:space:],]+|[[:space:]]*<[^>]+>)/, "", text)) score += 2
        if (text ~ /^[[:space:]][[:space:]]+[^[:space:]]/ ||
            (text ~ /^[[:space:]]*$/ && has_description_below(line, indent))) score += 2

        if (name in selected_line && score > best_score[name]) {
            selected_line[name] = line
            selected_column[name] = column
            best_score[name] = score
        }
        if (!sub(/^[[:space:]]*[,\/|][[:space:]]*/, "", text)) break
    }
}

FILENAME == ARGV[1] {
    help_line[FNR] = $0
    line_count = FNR
    next
}

{
    separator = index($0, ":")
    if (separator == 0) next

    line_number = substr($0, 1, separator - 1)
    option = substr($0, separator + 1)
    if (!(option in selected_line)) {
        order[++count] = option
        selected_line[option] = line_number
        # Stable sort keeps prose mentions in extraction order after any header.
        selected_column[option] = length(help_line[line_number]) + 1
    }
}

END {
    for (line = 1; line <= line_count; line++) {
        if (help_line[line] ~ /^[[:space:]]*(-|‐)/) scan_header(line)
    }
    for (i = 1; i <= count; i++) {
        option = order[i]
        print selected_line[option] ":" selected_column[option] ":" option
    }
}
