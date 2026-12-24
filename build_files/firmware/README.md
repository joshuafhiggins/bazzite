# firmware

Mountpoint for the `firmware` submodule, bind-mounted here by the Containerfile.
It has to exist in the read-only `/ctx` mount, or runc fails to create it at build time.
