let
  inferFormat =
    file:
    if builtins.match ".*\\.env$" file != null then
      "dotenv"
    else if builtins.match ".*\\.(yaml|yml)$" file != null then
      "yaml"
    else if builtins.match ".*\\.(txt|pem)$" file != null then
      "binary"
    else
      null;
in
{
  mkSecret =
    {
      file,
      ...
    }@args:
    let
      format = args.format or (inferFormat file);
    in
    {
      sopsFile = "${../.}/${file}";
    }
    // (if format != null then { inherit format; } else { })
    // builtins.removeAttrs args [ "file" ];
}
