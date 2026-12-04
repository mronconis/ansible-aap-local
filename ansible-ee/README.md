

## Create EE
```bash
ansible-builder create
```

## Build EE 
```bash
podman build \
		-f context/Containerfile \
		--manifest aap-ee-patching:1.0.0 \
		--no-cache \
		context
```

## Run EE
```bash
ansible-navigator run playbook.yml --execution-environment aap-ee-patching:1.0.0 -m stdout
```


