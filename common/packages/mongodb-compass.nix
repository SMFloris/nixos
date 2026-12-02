{ mongodb-compass, fetchurl }:

mongodb-compass.overrideAttrs (old: rec {
  version = "1.52.0";
  src = fetchurl {
    url = "https://downloads.mongodb.com/compass/mongodb-compass_${version}_amd64.deb";
    hash = "sha256-dXqIpCzakaWQyuwHw3J5JzeVVYOg97WodUPBpfxdTEI=";
  };
  meta = old.meta // { platforms = [ "x86_64-linux" ]; };
})
