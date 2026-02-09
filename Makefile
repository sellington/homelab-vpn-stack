# VPN Stack Deployment Makefile

NOMAD_ADDR ?= http://10.1.1.56:4646
JOB_NAME = vpn-stack

.PHONY: deploy status logs stop restart validate

## Deploy or update the VPN stack (Gluetun + qBittorrent + SABnzbd)
deploy:
	@echo "Deploying VPN Stack..."
	@nomad job run vpn-stack.nomad

## Deploy with forced image pull
update:
	@echo "Deploying VPN Stack with image pull..."
	@nomad job run -var="update=true" vpn-stack.nomad

## Check current job status
status:
	@nomad job status $(JOB_NAME)

## View service allocation status
alloc:
	@nomad job status -verbose $(JOB_NAME) | grep -A5 Allocations

## Follow Gluetun logs
logs-gluetun:
	@nomad alloc logs -f $$(nomad job allocs -t '{{range .}}{{if eq .TaskGroup "downloaders"}}{{if eq .ClientStatus "running"}}{{.ID}}{{end}}{{end}}{{end}}' $(JOB_NAME)) gluetun

## Follow qBittorrent logs
logs-qbit:
	@nomad alloc logs -f $$(nomad job allocs -t '{{range .}}{{if eq .TaskGroup "downloaders"}}{{if eq .ClientStatus "running"}}{{.ID}}{{end}}{{end}}{{end}}' $(JOB_NAME)) qbittorrent

## Follow SABnzbd logs
logs-sab:
	@nomad alloc logs -f $$(nomad job allocs -t '{{range .}}{{if eq .TaskGroup "downloaders"}}{{if eq .ClientStatus "running"}}{{.ID}}{{end}}{{end}}{{end}}' $(JOB_NAME)) sabnzbd

## Stop the job (preserves data)
stop:
	@echo "Stopping VPN Stack (data preserved)..."
	@nomad job stop $(JOB_NAME)

## Restart the service
restart: stop
	@sleep 2
	@$(MAKE) deploy

## Validate Nomad job syntax
validate:
	@nomad job validate vpn-stack.nomad

## Check VPN IP (should show NordVPN IP)
vpn-ip:
	@nomad alloc exec $$(nomad job allocs -t '{{range .}}{{if eq .TaskGroup "downloaders"}}{{if eq .ClientStatus "running"}}{{.ID}}{{end}}{{end}}{{end}}' $(JOB_NAME)) gluetun wget -qO- https://api.ipify.org
