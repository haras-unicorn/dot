let
  apiSubmodule = { lib, ... }: {
    options = {
      url = lib.mkOption {
        type = lib.types.str;
        description = "API base url";
      };

      model = lib.mkOption {
        type = lib.types.str;
        description = "Model id";
      };
    };
  };

  multimodalApiSubmodule = { lib, ... }: {
    imports = [ apiSubmodule ];

    options = {
      context = lib.mkOption {
        type = lib.types.ints.unsigned;
        description = "Allocated context size";
      };

      vision = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Whether the API supports vision";
      };

      tpsIn = lib.mkOption {
        type = lib.types.ints.unsigned;
        description = "Token speed in tokens per second for input";
      };

      tpsOut = lib.mkOption {
        type = lib.types.ints.unsigned;
        description = "Token speed in tokens per second for output";
      };
    };
  };

  embeddingApiSubmodule = apiSubmodule;

  mcpSubmodule = { lib, ... }: {
    options = {
      command = lib.mkOption {
        type = lib.types.str;
        description = "Program that runs the server over stdio";
      };

      args = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Arguments of the command";
      };

      env = lib.mkOption {
        type = lib.types.attrsOf lib.types.str;
        default = { };
        description = "Environment variables of the server";
      };
    };
  };

  harnessSubmodule = { lib, ... }: {
    options = {
      agents = lib.mkOption {
        type = lib.types.attrsOf (lib.types.listOf lib.types.str);
        default = { };
        description = "Command line of a session with an agent, by agent name";
      };
    };
  };
in
{
  self.homeModules.ai.value = { lib, ... }: {
    options.dot.ai = {
      harnesses = lib.mkOption {
        type = lib.types.attrsOf (lib.types.submodule harnessSubmodule);
        default = { };
        description = "AI coding harnesses that can be started, by name";
      };

      mcps = lib.mkOption {
        type = lib.types.attrsOf (lib.types.submodule mcpSubmodule);
        default = { };
        description = "MCP servers for the harnesses, by name";
      };
    };
  };

  self.nixosModules.ai.value = { lib, ... }: {
    options.dot = {
      ai = {
        apis = {
          gpu = lib.mkOption {
            type = lib.types.nullOr (lib.types.submodule multimodalApiSubmodule);
            default = null;
            description = "API running inference on the GPU";
          };
          cpu = lib.mkOption {
            type = lib.types.nullOr (lib.types.submodule multimodalApiSubmodule);
            default = null;
            description = "API running inference on the CPU";
          };
          embedding = lib.mkOption {
            type = lib.types.nullOr (lib.types.submodule embeddingApiSubmodule);
            default = null;
            description = "Embedding API";
          };
        };
      };
    };
  };
}
