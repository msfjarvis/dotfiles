{
  expireOverride =
    {
      lib,
      package,
      expired,
      message,
      override,
    }:
    lib.warnIf expired message (if expired then package else override package);
}
