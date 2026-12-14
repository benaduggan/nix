_:
{
  programs.tmux = {
    enable = true;
    historyLimit = 500000;
    escapeTime = 50;
    shortcut = "b";
    extraConfig = ''
      # ijkl arrow key style pane selection
      bind -n M-j select-pane -L
      bind -n M-i select-pane -U
      bind -n M-k select-pane -D
      bind -n M-l select-pane -R

      # split panes using | and -
      bind | split-window -h
      bind - split-window -v
      unbind '"'
      unbind %

      set-option -g mouse on
      set -g allow-passthrough on
      set -g default-terminal "xterm-256color"
      set-window-option -q -g utf8 on
    '';
  };
}
