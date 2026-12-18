# AI coding agents, from numtide's llm-agents flake.
#
# The outer function is the flake-parts module, so it can see `inputs`
# directly; no extraSpecialArgs needed.
{ inputs, ... }:
{
  flake.modules.homeManager.ai-tools =
    { lib, pkgs, ... }:
    let
      llmAgentPackages = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
      claude = "${llmAgentPackages.claude-code}/bin/claude";
      launcher = name: selectAccount: pkgs.writeShellScriptBin name ''
        ${selectAccount}
        exec ${claude} "$@"
      '';
      work = ''export CLAUDE_CONFIG_DIR="$HOME/.claude-work"'';
    in
    {
      home.packages = with llmAgentPackages; [
        (launcher "claude" work)
        (launcher "claude-work" work)
        (launcher "claude-private" "unset CLAUDE_CONFIG_DIR")
        codex
        gemini-cli
        tuicr
      ];

      # Use direct links so Claude can write its data outside the Nix store.
      # Run after home.file has installed any user-managed skills and settings.
      home.activation.claudeAccountLinks = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
        (
          umask 077
          private="$HOME/.claude"
          work="$HOME/.claude-work"
          dirs=(projects skills commands agents rules output-styles hooks plans todos tasks file-history paste-cache)
          files=(settings.json CLAUDE.md history.jsonl)

          if [[ -L "$work" || "$work" -ef "$private" ]]; then
            echo "Claude's work account needs a separate directory at $work" >&2
            exit 1
          fi
          for name in "''${dirs[@]}" "''${files[@]}"; do
            if [[ -e "$work/$name" || -L "$work/$name" ]]; then
              if [[ $(readlink -- "$work/$name") != "$private/$name" ]]; then
                echo "Preserve or move the conflicting $work/$name before activating" >&2
                exit 1
              fi
            fi
          done

          run mkdir -p -- "$work" "$private" "''${dirs[@]/#/$private/}"
          for name in "''${files[@]}"; do
            if [[ ! -e "$private/$name" && ! -L "$private/$name" ]]; then
              if [[ "$name" == settings.json ]]; then
                run bash -c 'set -C; echo "{}" > "$1"' _ "$private/$name"
              else
                run touch -- "$private/$name"
              fi
            fi
          done
          for name in "''${dirs[@]}" "''${files[@]}"; do
            if [[ ! -L "$work/$name" ]]; then
              run ln -sT -- "$private/$name" "$work/$name"
            fi
          done
        )
      '';
    };
}
