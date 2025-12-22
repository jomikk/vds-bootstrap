set -e
if [ -z "$1" ] || [ -z "$2" ] ; then
    echo "Usage: $0 {OLD_COMMIT_OR_BRANCH} {NEW_COMMIT_OR_BRANCH}"
    echo "Find memory leak using valgind"
    echo "Examples: $0 1c-14.8 1c-14.9 find leak in mchar, change for you modules"
    exit 1
fi


rm -rf /tmp/valgrind || true 
rm /tmp/known_leak.supp || true
mkdir /tmp/valgrind || true

function set_branch {
git clean -dfx
git checkout .
git fetch && git checkout origin/$1 && git branch -D $1 && git checkout -b $1 && git branch -u origin/$1 $1
git checkout $1
}

SOURCE=$(dirname "$0")
#set branch good
set_branch $1
# apply patch without exit on error
cat $SOURCE/install-vrunner-mem.patch | sed "s/###exit//" | patch -p1
#build and find known mem leak
CPPFLAGS="-DUSE_VALGRIND -Og" ./configure --enable-tap-tests --enable-debug --with-icu --enable-cassert &> /dev/null
make -s -j`nproc`
make -s -j`nproc` -C contrib
make check -C contrib/mchar
#processed leak 

cat /tmp/valgrind/* | $SOURCE/suppressions.sh >> /tmp/known_leak.supp

#set branch bad
rm -rf /tmp/valgrind/* 
set_branch $2
# apply patch with exit on error
cat $SOURCE/install-vrunner-mem.patch | sed "s/###exit/--exit-on-first-error=yes --error-exitcode=1/" | patch -p1
#build and find known mem leak
CPPFLAGS="-DUSE_VALGRIND -Og" ./configure --enable-tap-tests --enable-debug --with-icu --enable-cassert &> /dev/null
make -s -j`nproc`
make -s -j`nproc` -C contrib
cat /tmp/known_leak.supp >> src/tools/valgrind.supp
make check -C contrib/mchar