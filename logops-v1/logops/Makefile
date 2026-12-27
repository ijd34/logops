.RECIPEPREFIX = >
.PHONY: init build up down check report all

init:
> ./init.sh

build:
> docker compose build

up:
> docker compose up -d

down:
> docker compose down

check:
> ./check.sh

report:
> ./analyze.sh -log data/logs/access.log --top 10 --out out

all: init
> ./deploy.sh
> ./check.sh
