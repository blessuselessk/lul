{ den, ... }:
{
  den.aspects.aldair = {
    includes = [ den.batteries.define-user den.aspects.gopass ];

    user = { ... }: {
      description = "Aldair";
      isNormalUser = true;
      group = "users";
    };
  };
}
