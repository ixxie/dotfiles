{pkgs, ...}: {
  # Gandi, one account per service, each as GANDI_TOKEN:
  # `yo with gandi -- curl -H "Authorization: Bearer $GANDI_TOKEN" …` (in an
  # `sh -c`, so the variable expands inside the command). nixpkgs dropped
  # gandi-cli (unmaintained upstream, 2026-01), so the v5 REST API is driven
  # with curl + jq.
  yo.services.gandi.GANDI_TOKEN = "gandi-api-key";
  yo.services.gandi-cella.GANDI_TOKEN = "gandi-cella-api-key";

  home-manager.users.ixxie.home.packages = with pkgs; [
    jq
  ];
}
