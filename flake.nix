{
	inputs = {
		nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
		lak.url = "github:LAK132/lak";
	};

	outputs = { self, nixpkgs, lak }:
	let
		lib = nixpkgs.lib;
		forAllSystems = lib.genAttrs lib.platforms.linux;
	in
	{
		packages = forAllSystems (system:
		let
			pkgs = nixpkgs.legacyPackages.${system};
			lak-pkgs = lak.packages.${system};
			meson2nix = lak-pkgs.meson2nix;
			gitRev = self.shortRev or self.dirtyShortRev or "unknown";
		in
		{
			rye = pkgs.callPackage ./package.nix { inherit meson2nix gitRev; };
			default = self.packages.${system}.rye;
		});
	};
}
