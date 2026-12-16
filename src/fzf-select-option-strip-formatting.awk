{
    # Remove OSC 8 hyperlinks, SGR styles, and backspace overstrikes.
    # Preserve the preview line numbers.
    gsub(/\033\]8;[^\007\033]*(\007|\033\\)/, "")
    gsub(/\033\[[0-9;:]*m/, "")
    gsub(/.\010/, "")
    print
}
