---
title: NixOS Slides
description: Slide deck for tech sharing on 8/19/2026
author: Miccah
theme: gaia
auto-scaling: true
---

<style>
section {
  font-family: 'DejaVu Sans Mono', 'JetBrains Mono', monospace;
}
code, pre {
  font-family: 'DejaVu Sans Mono', 'JetBrains Mono', monospace;
}
</style>

# trying out NixOS as a dev machine

miccah


---

## disclaimer

<br>

I am not an expert in this subject!

This is simply sharing my experience, what I like, and what I don't like.


---

## what?

- home server running NixOS for all my side projects
- essentially a mainframe for development
- ssh into a tmux session with all dependencies installed

<!-- one user per project -->

```
ssh xdp@dev
```

---

## nix?

<!-- Nix is a lot of things.. -->
- Nix itself is an entire ecosystem <!-- which I'm not qualified to speak about -->
- **NixOS** is a Linux operating system built around the Nix **package manager**
- takes a declarative approach to system configuration

<!-- it's like if functional programmers wrote an operating system -->

---

## nix?


```nix
  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    curl
    file
    htop
    jq
    ripgrep
    tree
    wget
  ];
```
<!-- where is neovim? -->


---

```nix
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
  
    configure.packages.devConfig.start = with pkgs.vimPlugins; [
      nvim-treesitter.withAllGrammars   # syntax highlighting
      nvim-lspconfig                    # LSP configurations
      telescope-nvim                    # fuzzy finder
      plenary-nvim                      # library for most plugins
      gitsigns-nvim                     # git changes in the sign column
      which-key-nvim                    # show keybinds
      vim-surround                      # surround movements
      vim-moonfly-colors                # color scheme
      vim-slime                         # send text to a REPL/terminal
    ];
```


---

<style scoped>
.columns {
  display: grid;
  grid-template-columns: minmax(0, 3fr) minmax(0, 1fr);
  gap: 1rem;
}
</style>

<div class="columns">
<div>

```nix
  configure.customLuaRC = ''
    -- Show diagnostics inline.
    vim.diagnostic.config({ virtual_text = true })
  
    -- Set the global mapleader.
    vim.g.mapleader = " "
    vim.keymap.set({"n", "v"}, "<Space>", "<Nop>")
  
    -- Remap ; to :
    vim.keymap.set({"n", "v"}, ";", ":", { noremap = true })
  
    -- Remap <C-j/k> to swap tab focus.
    vim.keymap.set("n", "<C-j>", "gt", { noremap = true })
    vim.keymap.set("n", "<C-k>", "gT", { noremap = true })
  
    vim.o.completeopt = "menuone,noselect,fuzzy,popup" -- completion menu options
    vim.o.expandtab = true                             -- use spaces for tabs
    vim.o.ignorecase = true                            -- case insensitive; disable with \C
    vim.o.number = true                                -- line numbers
    vim.o.scrolloff = 5                                -- always keep 5 lines of padding around the cursor
    vim.o.shiftwidth = 2                               -- width of indentation
    vim.o.signcolumn = "yes"                           -- always draw the sign column
    vim.o.smartcase = true                             -- case sensitive on uppercase
    vim.o.smartindent = true                           -- smart indent on newline
    vim.o.splitbelow = true                            -- put the new window below
    vim.o.splitright = true                            -- put the new window to the right
    vim.o.tabstop = 2                                  -- width of a tab
    vim.o.termguicolors = true                         -- 24-bit RGB color
    vim.o.undofile = true                              -- persistent undos per buffer
    vim.o.updatetime = 250                             -- write the swap file after 250ms
  
    ...
  '';
```
</div>

<div>

```nix
  configure.customLuaRC = ''
    -- Turn on native completion whenever a server attaches.
    vim.api.nvim_create_autocmd("LspAttach", {
      callback = function(ev)
        vim.lsp.completion.enable(true, ev.data.client_id, ev.buf, { autotrigger = true })
        vim.keymap.set("n", "gd", vim.lsp.buf.definition, { buffer = ev.buf })
        vim.keymap.set("n", "<Leader>ca", vim.lsp.buf.code_action, { buffer = ev.buf })
  
        -- Format on save, using the attached server's formatter.
        local client = vim.lsp.get_client_by_id(ev.data.client_id)
        if client and client:supports_method("textDocument/formatting") then
          vim.api.nvim_create_autocmd("BufWritePre", {
            buffer = ev.buf,
            callback = function()
              vim.lsp.buf.format({ bufnr = ev.buf, id = client.id })
            end,
          })
        end
      end,
    })
  
    -- Enable any LSP server (config from nvim-lspconfig) whose binary is on $PATH,
    -- i.e. whatever the project's flake provides.
    local seen = {}
    for _, path in ipairs(vim.api.nvim_get_runtime_file("lsp/*.lua", true)) do
      local name = vim.fn.fnamemodify(path, ":t:r")
      if not seen[name] then
        seen[name] = true
        local ok, cfg = pcall(function() return vim.lsp.config[name] end)
        local cmd = ok and cfg and cfg.cmd
        local exe = type(cmd) == "table" and cmd[1] or nil
        if exe and vim.fn.executable(exe) == 1 then
          vim.lsp.enable(name)
        end
      end
    end
  
    -- Show diagnostics inline.
    vim.diagnostic.config({ virtual_text = true })
  
    -- Set the global mapleader.
    vim.g.mapleader = " "
    vim.keymap.set({"n", "v"}, "<Space>", "<Nop>")
  
    -- Remap ; to :
    vim.keymap.set({"n", "v"}, ";", ":", { noremap = true })
  
    -- Remap <C-j/k> to swap tab focus.
    vim.keymap.set("n", "<C-j>", "gt", { noremap = true })
    vim.keymap.set("n", "<C-k>", "gT", { noremap = true })
  
    -- Use <CR> to select from the autocomplete menu.
    vim.keymap.set("i", "<CR>", function()
      if vim.fn.pumvisible() == 1 then
        local selected = vim.fn.complete_info({ "selected" }).selected
        return selected ~= -1 and "<C-y>" or "<C-e><CR>"
      end
      return "<CR>"
    end, { expr = true })
  
    vim.keymap.set("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" })
  
    -- Complete words from all other tmux panes.
    function _G.tmux_complete(findstart, base)
      if findstart == 1 then                         -- locate start of the keyword
        local line, col = vim.fn.getline("."), vim.fn.col(".") - 1
        local s = col
        while s > 0 and line:sub(s, s):match("%S") do s = s - 1 end
        return s
      end
      if not vim.env.TMUX then return {} end
      local words, seen = {}, {}
      local self = vim.env.TMUX_PANE                  -- skip nvim's own pane
      for _, pane in ipairs(vim.fn.systemlist({ "tmux", "list-panes", "-a", "-F", "#{pane_id}" })) do
        if pane ~= self then
          local text = vim.fn.system({ "tmux", "capture-pane", "-p", "-J", "-S", "-10", "-t", pane })
          for w in text:gmatch("%S+") do
            if #w > 2 and not seen[w]
               and (base == "" or w:sub(1, #base):lower() == base:lower()) then
              seen[w] = true
              words[#words + 1] = { word = w, menu = "[tmux]", dup = 0 }
            end
          end
        end
      end
      return words
    end
  
    vim.o.completefunc = "v:lua.tmux_complete"
    vim.opt.complete:append("F")   -- F = use 'completefunc' as a <C-n> source
  
    vim.o.completeopt = "menuone,noselect,fuzzy,popup" -- completion menu options
    vim.o.expandtab = true                             -- use spaces for tabs
    vim.o.ignorecase = true                            -- case insensitive; disable with \C
    vim.o.number = true                                -- line numbers
    vim.o.scrolloff = 5                                -- always keep 5 lines of padding around the cursor
    vim.o.shiftwidth = 2                               -- width of indentation
    vim.o.signcolumn = "yes"                           -- always draw the sign column
    vim.o.smartcase = true                             -- case sensitive on uppercase
    vim.o.smartindent = true                           -- smart indent on newline
    vim.o.splitbelow = true                            -- put the new window below
    vim.o.splitright = true                            -- put the new window to the right
    vim.o.tabstop = 2                                  -- width of a tab
    vim.o.termguicolors = true                         -- 24-bit RGB color
    vim.o.undofile = true                              -- persistent undos per buffer
    vim.o.updatetime = 250                             -- write the swap file after 250ms
  
    -- Remove highlights with <Esc>
    vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>")
  
    -- Custom clipboard commands.
    vim.o.clipboard = "unnamedplus"
    vim.g.clipboard = {
      name = 'OSC-52 + local clipboard',
      copy = {
        ["+"] = {'yank'},
        ["*"] = {'yank'},
      },
      paste = {
        ["+"] = {'put'},
        ["*"] = {'put'},
      },
      cache_enabled = true,
    }
  
    -- Slime configuration.
    vim.g.slime_target = "tmux"
    vim.g.slime_default_config = { socket_name = "default", target_pane = "{last}" }
    vim.keymap.set("x", "<Enter>", "<Plug>SlimeRegionSend", { remap = true })
    vim.keymap.set("n", "<Leader>s", "<Plug>SlimeConfig", { remap = true })
    -- Only ask for the target pane.
    vim.cmd([[
      function! SlimeOverrideConfig()
        if !exists("b:slime_config")
          let b:slime_config = {"socket_name": "default", "target_pane": ""}
        endif
        let b:slime_config["socket_name"] = "default"
        let b:slime_config["target_pane"] = input("tmux target pane: ", b:slime_config["target_pane"], "custom,slime#targets#tmux#pane_names")
      endfunction
    ]])
  
    -- Colorscheme.
    vim.cmd [[colorscheme moonfly]]
  '';
```

</div>
</div>


---

## why?

- dependency management
- reproducible
- isolation

* **why not?**


---

<style scoped>
.columns {
  display: grid;
  grid-template-columns: minmax(0, 1fr) minmax(0, 1fr);
  gap: 1rem;
}
</style>

## how?

<div class="columns">

<div>

- one user per project
- have dependencies installed

</div>

<div>

* create users declaritively
* flakes

</div>
</div>


---

## how?

```nix
[
  { name = "blog"; origin = "git@github.com:miccah/miccah.github.io"; }
  { name = "ez"; origin = "git@github.com:miccah/planck-ez"; }
  { name = "pg"; origin = "git@github.com:miccah/just-use-postgres"; }
  { name = "scratch"; }
  { name = "xdp"; groups = [ "wheel" ]; origin = "git@github.com:miccah/xdp-tutorial"; }
]
```


---

## how?

```nix
{
  description = "scratch";
  inputs = { nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05"; };
  outputs = { self, nixpkgs }:
  let
    system = "x86_64-linux";
    pkgs = import nixpkgs { inherit system; };
  in {
    devShells.${system}.default = pkgs.mkShell {
      packages = with pkgs; [
        # Add packages here.
        marp-cli
        python3
      ];
    };
  };
}
```

---

## some things I think are cool

```bash
» nix-shell -p cowsay --run 'cowsay nix!'
 ______
< nix! >
 ------
        \   ^__^
         \  (oo)\_______
            (__)\       )\/\
                ||----w |
                ||     ||
```


---

## some things I think are cool

<!-- nix encourages using free software by making it opt-in to install unfree programs -->
<!-- you can also define your own scripts that are available system-wide -->

```nix
  # List packages installed in system profile.
  nixpkgs.config.allowUnfree = true;
  environment.systemPackages = with pkgs; [
    claude-code
    genFlakeScript
    putScript
    yankScript
  ];
```


---

## some things I think are cool


```nix
{ pkgs }:

{ groups ? [], ghCollaborators ? [], ... }: {
  isNormalUser = true;
  extraGroups = groups;
  createHome = true;
  shell = pkgs.zsh;

  openssh.authorizedKeys = {
    keys = [
      # ThinkPad
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILcmZvqQZ3v6nPqiLJtZEJPo57lRbp8udyPGtOhAAgqx"
      # MacBook Pro
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFBKWLNpvUoQPX8/8C5i8CV2K4SZZVZCATbv4ypx+R7Y"
      # MacBook Pro (work)
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINGb1cQBKRmqbmic7sbuEQx2R08SOMW39E0lD9LpPM7I"
    ];
    keyFiles = map (u: builtins.fetchurl "https://github.com/${u}.keys")
      ghCollaborators;
  };
}
```


---

## some things I think are cool

```bash
» nixos-rebuild list-generations | head -5
```

```
Generation  Build-date           NixOS version            Kernel   Configuration Revision  Specialisation  Current
248         2026-08-18 13:22:54  26.05.3869.95ca1e203c07  6.18.37  Unknown                 []              True
247         2026-08-18 12:45:14  26.05.3869.95ca1e203c07  6.18.37  Unknown                 []              False
246         2026-08-18 12:44:30  26.05.3869.95ca1e203c07  6.18.37  Unknown                 []              False
245         2026-08-17 12:55:00  26.05.3869.95ca1e203c07  6.18.37  Unknown                 []              False
244         2026-08-17 12:55:17  26.05.3869.95ca1e203c07  6.18.37  Unknown                 []              False
243         2026-08-17 12:54:38  26.05.3869.95ca1e203c07  6.18.37  Unknown                 []              False
```

---
<!-- _class: lead -->
<!-- _backgroundColor: black -->

# demo
