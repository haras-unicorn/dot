{ lib, ... }:

let
  assets = ../../assets/ai;
  skillsDir = assets + "/skills";
  agentsDir = assets + "/agents";

  frontMatterFence = "\n+++\n";

  agentMcpServers = [
    "git"
    "filesystem"
    "nix"
    "web"
  ];

  markdownFilesIn =
    dir:
    lib.filterAttrs (file: type: type == "regular" && lib.hasSuffix ".md" file) (builtins.readDir dir);

  namedByFile =
    load: dir:
    lib.mapAttrs' (file: _: lib.nameValuePair (lib.removeSuffix ".md" file) (load file)) (
      markdownFilesIn dir
    );

  loadAgent =
    file:
    let
      name = lib.removeSuffix ".md" file;
      text = builtins.readFile (agentsDir + "/${file}");
      parts = lib.splitString frontMatterFence (lib.removePrefix "+++\n" text);
      meta = builtins.fromTOML (builtins.head parts);
      prompt = lib.removePrefix "\n" (lib.concatStringsSep frontMatterFence (builtins.tail parts));
      agent = {
        extraMcpServers = [ ];
      }
      // meta
      // {
        inherit name prompt;
      };
    in
    assert lib.assertMsg (
      lib.hasPrefix "+++\n" text && builtins.length parts > 1
    ) "agent ${name} needs TOML front matter between two +++ lines";
    assert lib.assertMsg (agent ? description) "agent ${name} needs a description";
    assert lib.assertMsg (builtins.elem (agent.base or null) [
      "keep"
      "drop"
    ]) "agent ${name} needs base = \"keep\" or \"drop\"";
    agent;
in
{
  self.lib.ai = {
    context = builtins.readFile (assets + "/AGENTS.md");

    skills = namedByFile (file: skillsDir + "/${file}") skillsDir;

    agents = namedByFile loadAgent agentsDir;

    harnessConfigFile = "harness.yml";

    # NOTE: the servers an agent has to be kept from are the ones of the
    # registry that are neither for every agent nor among its own extra ones
    deniedMcpServers =
      servers: agent:
      let
        allowed = agentMcpServers ++ agent.extraMcpServers;
        unknown = lib.subtractLists servers allowed;
      in
      assert lib.assertMsg (unknown == [ ])
        "agent ${agent.name} is allowed MCP servers that do not exist: ${builtins.concatStringsSep ", " unknown}";
      lib.subtractLists allowed servers;
  };
}
