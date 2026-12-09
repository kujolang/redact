# Markdown link audit performance

The link audit reuses the parsed heading anchors for each destination during one run. Each link still has its own target and fragment checks.

On Intel macOS with Python 3.10, six alternating runs of the full audit with 300 links to an 800-heading synthetic document took a median of 2,358.59 ms before and 162.77 ms after. Both variants produced identical output.
