#!/bin/sh
set -e
zola build
rsync -avz --delete public/ root@wissen-ahrensburg.de:/var/www/coding-ahrensburg.de/