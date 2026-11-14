FROM ubuntu:26.04

# Use this to check whether .dockerignore is ignoring enough and you're saving
# space when testing locally.
#
# docker build -t size-test . \
# && docker run --rm -it size-test \
#    bash -c 'du -sh /home/builder/toktok-stack && find /home/builder/toktok-stack' \
#    > tmp/dockerfiles.txt
COPY . /home/builder/toktok-stack/
