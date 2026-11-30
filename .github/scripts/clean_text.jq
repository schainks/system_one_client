# Shared jq helpers for text that came from outside (issues, web pages, model output).
# Used with `jq -L .github/scripts 'include "clean_text"; ...'`.

# Removes what a person reading the rendered page would not see but a model would:
# HTML comments and invisible or direction-changing characters.
def visible:
  gsub("<!--[\\s\\S]*?(-->|$)"; "")
  | gsub("[\\x{00AD}\\x{200B}-\\x{200F}\\x{202A}-\\x{202E}\\x{2060}-\\x{2064}\\x{FEFF}\\x{E0000}-\\x{E007F}]"; "");

# Makes model-written text safe to post from a workflow: nothing hidden, no images
# (they can carry tracking URLs), no user mentions, and a length cap.
def postable($max):
  visible
  | gsub("!\\[[^\\]]*\\]\\([^)]*\\)"; "")
  | gsub("<img[^>]*>"; ""; "i")
  | gsub("@(?=[A-Za-z0-9])"; "@​")
  | .[0:$max];

# One line, for titles.
def one_line($max): postable($max) | gsub("[\\r\\n\\t]+"; " ") | gsub("^\\s+|\\s+$"; "");
