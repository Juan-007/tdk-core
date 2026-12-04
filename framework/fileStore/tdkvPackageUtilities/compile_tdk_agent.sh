#!/bin/bash
##########################################################################
# If not stated otherwise in this file or this component's Licenses.txt
# file the following copyright and licenses apply:
#
# Copyright 2025 RDK Management
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
# http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
##########################################################################

if [ "${DEBUG:-0}" = "1" ]; then
    echo "Running as: $(whoami)"
    echo "HOME: $HOME"
    echo "netrc exists? $(ls -l $HOME/.netrc 2>/dev/null)"
fi

SRC_CURL="https://curl.se/download/curl-7.82.0.tar.xz"
SRC_JSONCPP="https://github.com/open-source-parsers/jsoncpp/archive/refs/tags/1.8.4.tar.gz"
SRC_TINYXML2="https://github.com/leethomason/tinyxml2.git"
SRC_TDK="https://github.com/rdkcentral/tdk-video.git"
SRC_ASSIMP="https://github.com/assimp/assimp.git"
SRC_WESTEROS="https://code.rdkcentral.com/r/components/opensource/westeros"
SRC_EGL="https://github.com/raspberrypi/userland.git"
SRC_XKBCOMMON="http://xkbcommon.org/download/libxkbcommon-0.5.0.tar.xz"
SRC_VULKAN_HEADER="https://github.com/KhronosGroup/Vulkan-Headers.git"
SRC_VULKAN_TOOLS="https://github.com/KhronosGroup/Vulkan-Tools.git"
SRC_OSS_REFERENCE="https://github.com/rdkcentral/meta-rdk-oss-reference.git"

DIR_CURL="curl-7.82.0"
DIR_JSONCPP="jsoncpp-1.8.4"
DIR_TINYXML2="tinyxml2"
DIR_XKBCOMMON="libxkbcommon-0.5.0"
DIR_TDK="tdk-video"

ROOT_DIR=$PWD
mkdir -p logs json_temp
TDK_SOURCE_DIR=${ROOT_DIR}/${DIR_TDK}
SYSROOT=${ROOT_DIR}/sysroots
SKIP_PLATFORM="FALSE"
INSTALLED_VULKAN_HEADERS="FALSE"
vkmark_compiled="FALSE"
vkcube_compiled="FALSE"
ENABLE_FIREBOLT_NATIVE="TRUE"
FIREBOLT_NATIVE_ARTIFACT=""

PLATFORM_GIVEN=$1
if [[ "$PLATFORM_GIVEN" == "AMLOGIC" ]]; then
    PLATFORM="AMLOGIC"
elif [[ "$PLATFORM_GIVEN" == "BROADCOM" ]]; then
    PLATFORM="BROADCOM"
elif [[ "$PLATFORM_GIVEN" == "RPI4" ]]; then
    PLATFORM="RPI4"
elif [[ "$PLATFORM_GIVEN" == "REALTEK" ]]; then
    PLATFORM="REALTEK"
else
    SKIP_PLATFORM="TRUE"
    PLATFORM=""
fi

. "$(dirname "$0")/configure.txt"

if [ -z "$PLATFORM" ]; then
    echo -e "\nNO PLATFORM Selected, creating Generic_TDK_Package\n"
else
    echo -e "\nPLATFORM Selected as $PLATFORM\n"
fi

REQUIRED_PACKAGES="libtool m4 autoconf build-essential automake"
for REQUIRED_PKG in $REQUIRED_PACKAGES; do
    PKG_OK=$(dpkg-query -W --showformat='${Status}\n' "$REQUIRED_PKG" | grep "install ok installed")
    if [ -z "$PKG_OK" ]; then
        echo "No $REQUIRED_PKG"
        echo "Please install using: sudo apt-get install $REQUIRED_PKG"
        exit 1
    fi
done

LOG_FILE=$ROOT_DIR/logs/$(date +%F_%T)_$PLATFORM.log
echo -e "\nMonitor \e[1;31m  $LOG_FILE \e[0m for more logs \n"

if [ -f "$SDK_INSTALL_SCRIPT" ]; then
    echo -e "\e[1;42m SDK INSTALL SCRIPT: FOUND \e[0m \n" 2>&1 | tee -a "$LOG_FILE"
else
    echo -e "\e[1;41m SDK INSTALL SCRIPT: NOT FOUND \e[0m\n" 2>&1 | tee -a "$LOG_FILE"
    exit 1
fi

download_source_code()
{
    echo -e "Download the source code of all dependent packages\n" 2>&1 | tee -a "$LOG_FILE"
    packages="CURL JSONCPP TINYXML2 XKBCOMMON"
    for package in $packages; do
        DIR_VAR="DIR_$package"
        destination="${!DIR_VAR}"
        SRC_URL=SRC_$package
        filename="$(basename "${!SRC_URL}")"
        if [[ -d "$destination" ]]; then
            echo "$package - source directory $destination is already present" 2>&1 | tee -a "$LOG_FILE"
            continue
        fi
        echo "Downloading $package from ${!SRC_URL}" 2>&1 | tee -a "$LOG_FILE"
        if [[ ${!SRC_URL} == *.git ]]; then
            git clone "${!SRC_URL}" "$destination" | tee -a "$LOG_FILE"
        else
            if [[ ! -f "$filename" ]]; then
                wget --no-check-certificate --waitretry=0 --tries=5 "${!SRC_URL}"
            fi
            tar -xf "$filename"
        fi
    done
}

install_sdk()
{
    echo -e "Installing $SDK_INSTALL_SCRIPT in $SDK_INSTALL_PATH\n" 2>&1 | tee -a "$LOG_FILE"
    if [ -d "$SDK_INSTALL_PATH" ]; then
        echo -e "SDK is already installed in $SDK_INSTALL_PATH" 2>&1 | tee -a "$LOG_FILE"
    else
        printf "%s\nY\n" "$SDK_INSTALL_PATH" | "$SDK_INSTALL_SCRIPT"
    fi
    SYSROOT_PATH="$(ls "$SDK_INSTALL_PATH/sysroots" -1 | head -n1)"
    SYSROOT="$SDK_INSTALL_PATH/sysroots/$SYSROOT_PATH"
    echo "SDK_INSTALL_PATH : $SDK_INSTALL_PATH"
    source "$SDK_INSTALL_PATH/environment-setup-armv7vet2hf-neon-rdk-linux-gnueabi"
    TARGET_HOST="${CROSS_COMPILE##*/}"
    TARGET_HOST="${TARGET_HOST%-}"
    if [[ -z "$TARGET_HOST" ]]; then
        echo "Unable to determine target host from CROSS_COMPILE"
        exit 1
    fi
    echo -e "\e[1;42m SOURCE SDK : SUCCESS \e[0m \n" 2>&1 | tee -a "$LOG_FILE"
    export includedir="/usr/include/"
}

# Function: compile_XKBCOMMON
# Description: Compiles XKBCOMMON if it is not already compiled and copies to sysroot of toolchain.
# Parameters: None
# Return: None
compile_XKBCOMMON()
{
    echo -e "Entering $DIR_XKBCOMMON\n" 2>&1 | tee -a $LOG_FILE
    cd $DIR_XKBCOMMON

    compile_status="$(find $SYSROOT -iname libxkbcommon.so.0.0.0)"
    if [ ! -z "${compile_status}" ]; then
        echo -e "XKBCOMMON is already compiled and library is present in the current directory\n" 2>&1 | tee -a $LOG_FILE
        echo -e "\e[1;42m COMPILE XKBCOMMON : SKIPPED \e[0m \n" 2>&1 | tee -a $LOG_FILE
    else
	echo -e "Compiling XKBCOMMON \n"
	./configure --host="$TARGET_HOST" --disable-x11 >> $LOG_FILE 2>&1
	make >> $LOG_FILE 2>&1
	sudo cp .libs/* $SYSROOT/usr/lib
	sudo cp -r xkbcommon  $SYSROOT/usr/include/
    fi
    cd $ROOT_DIR
}

# Function: compile_JSONCPP
# Description: Compiles JSONCPP if it is not already compiled and copies to sysroot of toolchain.
# Parameters: None
# Return: None
compile_JSONCPP() 
{
    echo -e "Entering $DIR_JSONCPP\n" 2>&1 | tee -a $LOG_FILE
    cd $DIR_JSONCPP

    compile_status="$(find $SYSROOT -iname libjsoncpp.so.1.8.4)"
    if [ ! -z "${compile_status}" ]; then
        echo -e "JSONCPP is already compiled and library is present in the current directory\n" 2>&1 | tee -a $LOG_FILE
        echo -e "\e[1;42m COMPILE JSONCPP : SKIPPED \e[0m \n" 2>&1 | tee -a $LOG_FILE
    else
	echo -e "Compiling JSONCPP \n"
	echo -e "Deleting any other libs for JSONCPP"
        find $SYSROOT/usr/lib  -iname "libjsoncpp*" | while read -r file; do
             echo "Deleting $file"
             rm "$file"
        done
        mkdir -p build
        cd build/
        cmake .. -DBUILD_SHARED_LIBS=ON -DJSONCPP_WITH_PKGCONFIG_SUPPORT=OFF -DBUILD_TESTING=OFF -DJSONCPP_WITH_TESTS=OFF >> $LOG_FILE 2>&1
        make CFLAGS="-DBUILD_SHARED_LIBS=ON -DJSONCPP_WITH_PKGCONFIG_SUPPORT=OFF -DBUILD_TESTING=OFF -DJSONCPP_WITH_TESTS=OFF" prefix=${ROOT_DIR}/sysroots>> $LOG_FILE 2>&1
	mkdir -p $ROOT_DIR/json_temp/
	cp src/lib_json/libjsoncpp* $ROOT_DIR/json_temp/
	cp src/lib_json/libjsoncpp* $SYSROOT/usr/lib/
	mkdir -p $SYSROOT/usr/include/jsoncpp
	cp -r ../include/json/ $SYSROOT/usr/include/jsoncpp/
	cp -r ../include/json/ $SYSROOT/usr/include/
    fi
    cd $ROOT_DIR
}

# Function: compile_TINYXML2
# Description: Compiles TINYXML2 if it is not already compiled and copies to sysroot of toolchain.
# Parameters: None
# Return: None
compile_TINYXML2()
{
    echo -e "Entering $DIR_TINYXML2\n" 2>&1 | tee -a $LOG_FILE
    cd $DIR_TINYXML2
    git checkout bf15233ad88390461f6ab0dbcf046cce643c5fcb >> $LOG_FILE 2>&1

    compile_status="$(find $SYSROOT -iname libtinyxml2.so.8.0.0)"
    header_file_status="$(find $SYSROOT -iname tinyxml2.h)"
    if [ ! -z "${compile_status}" ] && [ ! -z "${header_file_status}" ]; then
        echo -e "TINYXML2 is already compiled and library is present in the current directory\n" 2>&1 | tee -a $LOG_FILE
        echo -e "\e[1;42m COMPILE TINYXML2 : SKIPPED \e[0m \n" 2>&1 | tee -a $LOG_FILE
	cp $SYSROOT/usr/lib/libtinyxml2* $ROOT_DIR/json_temp/
    else
        echo -e "Compiling TINYXML2 \n"
        mkdir -p build
	cd build
	cmake .. -DBUILD_SHARED_LIBS=ON -DCMAKE_INSTALL_PREFIX=$SDKTARGETSYSROOT/usr >> $LOG_FILE 2>&1
	echo -e "Compiling TINYXML2  \n"
	make -j$(nproc)	>> $LOG_FILE 2>&1
	make install >> $LOG_FILE 2>&1
        echo -e "\n\n" >> $LOG_FILE 2>&1
        echo "Check for the TINYXML2 shared library" 2>&1 | tee -a $LOG_FILE
	status="$(find ./ -iname libtinyxml2.so.8.0.0)"
        if [ ! -z "${status}" ]; then
            echo -e "\e[1;42m COMPILE TINYXML2 : SUCCESS \e[0m \n" 2>&1 | tee -a $LOG_FILE
        else
            echo -e "\e[1;41m COMPILE TINYXML2 : FAILURE \e[0m \n" 2>&1 | tee -a $LOG_FILE
            exit
        fi
	#Copy the shared library and header files to sysroot folder and create softlink to the library
 	find $SYSROOT/usr/lib  -iname "libtinyxml2*" | while read -r file; do
            echo "Deleting $file"
            rm "$file"
        done
        echo -e "Copying libs and headers for TINYXML2 to sysroot path \n" 2>&1 | tee -a $LOG_FILE
	mkdir -p $ROOT_DIR/json_temp/
        cp libtinyxml2* $ROOT_DIR/json_temp/
        cp libtinyxml2* $SYSROOT/usr/lib/
        cp ../tinyxml2.h $SYSROOT/usr/include
    fi
    cd $ROOT_DIR
}

# Function: update_m4
# Description: Updates m4 package in the sysroot if required.
# Parameters: None
# Return: None
update_m4()
{
    cd $SDKTARGETSYSROOT
    cd ..
    cd x86_64-*linux
    cp ${ROOT_DIR}/m4_1.4.18.tgz .
    tar -xf m4_1.4.18.tgz
    rm m4_1.4.18.tgz
    cd $ROOT_DIR
}

# Function: install_packages
# Description: Installs headers/libraries from external package.
# Parameters: None
# Return: None
install_packages()
{
    cd $ROOT_DIR
    Packages="$(find $ROOT_DIR -iname Packages.tgz)"
    if [  -z "$Packages" ];then
	echo -e "Packages.tgz not found"
	exit 1
    fi
    tar -xf Packages.tgz
    gstreamer_package="$(find $ROOT_DIR -iname gstreamer.tgz)"
    gst_h="$(find $SDKTARGETSYSROOT -iname gst.h)"
    if [ ! -z "${gstreamer_package}" ] && [  -z "${gst_h}" ]; then
	echo -e "Copying gstreamer1.0 headers and libraries\n" 2>&1 | tee -a $LOG_FILE
        cd $SDKTARGETSYSROOT
	cp -u $gstreamer_package $SDKTARGETSYSROOT
	gstreamer_package_name=$(basename "$gstreamer_package")
	tar -xf $gstreamer_package_name
	rm $SDKTARGETSYSROOT/$gstreamer_package_name
    fi
    cd $ROOT_DIR
    gstreamer_plugins_base_package="$(find $ROOT_DIR -iname gstreamer_plugins_base.tgz)"
    gstaudioclock_h="$(find $SDKTARGETSYSROOT -iname gstaudioclock.h)"
    if [ ! -z "${gstreamer_plugins_base_package}" ] && [  -z "${gstaudioclock_h}" ]; then
	echo -e "Copying gstreamer1.0-plugins-base headers and libraries\n" 2>&1 | tee -a $LOG_FILE
        cd $SDKTARGETSYSROOT
        cp -u $gstreamer_plugins_base_package $SDKTARGETSYSROOT
        gstreamer_plugins_base_package_name=$(basename "$gstreamer_plugins_base_package")
        tar -xf $gstreamer_plugins_base_package_name
	rm $SDKTARGETSYSROOT/$gstreamer_plugins_base_package_name
    fi
    cd $ROOT_DIR
    glib_2_0_package="$(find $ROOT_DIR -iname glib2.0.tgz)"
    glib_h="$(find $SDKTARGETSYSROOT -iname glibconfig.h)"
    if [ ! -z "${glib_2_0_package}" ] && [  -z "${glib_h}" ]; then
	echo -e "Copying glib-2.0 headers and libraries\n" 2>&1 | tee -a $LOG_FILE
	cd $SDKTARGETSYSROOT
        cp -u $glib_2_0_package $SDKTARGETSYSROOT
        glib_2_0_package_name=$(basename "$glib_2_0_package")
        tar -xf $glib_2_0_package_name
	rm $SDKTARGETSYSROOT/$glib_2_0_package_name
    fi
    libffi_package="$(find $ROOT_DIR -iname libffi.tgz)"
    libffi_lib="$(find $SDKTARGETSYSROOT -iname libffi.pc)"
    if [ ! -z "${libffi_package}" ] && [  -z "${libffi_lib}" ]; then
        echo -e "Copying libffi headers and libraries\n" 2>&1 | tee -a $LOG_FILE
        cd $SDKTARGETSYSROOT
        cp -u $libffi_package $SDKTARGETSYSROOT
        libffi_package_name=$(basename "$libffi_package")
        tar -xf $libffi_package_name
        rm $SDKTARGETSYSROOT/$libffi_package_name
    fi
    cd $ROOT_DIR
    wayland_package="$(find $ROOT_DIR -iname wayland.tgz)"
    wayland_h="$(find $SDKTARGETSYSROOT -iname wayland-client.h)"
    if [ ! -z "${wayland_package}" ] && [ -z "${wayland_h}" ]; then
        echo -e "Copying wayland headers and libraries\n" 2>&1 | tee -a $LOG_FILE
        cd $SDKTARGETSYSROOT
        cp -u $wayland_package $SDKTARGETSYSROOT
        wayland_package_name=$(basename "$wayland_package")
        tar -xf $wayland_package_name
        rm $SDKTARGETSYSROOT/$wayland_package_name
    fi
    wayland_protocols_package="$(find $ROOT_DIR -iname wayland_protocols.tgz)"
    wayland_protocols_pkgconfig="$(find $SDKTARGETSYSROOT -iname wayland-protocols.pc)"
    if [ -z "${wayland_protocols_pkgconfig}" ]; then
        echo -e "Copying wayland protocols\n" 2>&1 | tee -a $LOG_FILE
        cd $SDKTARGETSYSROOT
        cp -u $wayland_protocols_package $SDKTARGETSYSROOT
        wayland_protocols_package_name=$(basename "$wayland_protocols_package")
        tar -xf $wayland_protocols_package_name
        find $SDKTARGETSYSROOT -iname wayland-protocols.pc
        rm $SDKTARGETSYSROOT/$wayland_protocols_package_name
    fi
    glm_package="$(find $ROOT_DIR -iname glm.tgz)"
    glm_pkgconfig="$(find $SDKTARGETSYSROOT -iname glm.pc)"
    if [ -z "${glm_pkgconfig}" ]; then
        echo -e "Copying glm\n" 2>&1 | tee -a $LOG_FILE
        cd $SDKTARGETSYSROOT
        cp -u $glm_package $SDKTARGETSYSROOT
        glm_package_name=$(basename "$glm_package")
	echo -e "Untarring $glm_package_name"
        tar -xf $glm_package_name
        rm $SDKTARGETSYSROOT/$glm_package_name
    fi
    vulkan_loader_package="$(find $ROOT_DIR -iname vulkan_loader.tgz)"
    vulkan_loader_pkgconfig="$(find $SDKTARGETSYSROOT -iname vulkan.pc)"
    if [ -z "${vulkan_loader_pkgconfig}" ]; then
        echo -e "Copying vulkan_loader\n" 2>&1 | tee -a $LOG_FILE
        cd $SDKTARGETSYSROOT
        cp -u $vulkan_loader_package $SDKTARGETSYSROOT
        vulkan_loader_package_name=$(basename "$vulkan_loader_package")
        echo -e "Untarring $vulkan_loader_package_name"
        tar -xf $vulkan_loader_package_name
        rm $SDKTARGETSYSROOT/$vulkan_loader_package_name
    fi
    pcreposix_package="$(find $ROOT_DIR -iname additionial_libs.tgz)"
    pcreposix_lib="$(find $SDKTARGETSYSROOT -iname libpcrecpp.so)"
    if [ ! -z "${pcreposix_package}" ] && [ -z "${pcreposix_lib}" ]; then
	echo -e "Copying additional_libs \n" 2>&1 | tee -a $LOG_FILE
	cd $SDKTARGETSYSROOT
	cp $pcreposix_package $SDKTARGETSYSROOT
	pcreposix_package_name=$(basename "$pcreposix_package")
	tar -xf $pcreposix_package_name
	cd $SDKTARGETSYSROOT/additionial_libs/usr/lib
	cp * $SDKTARGETSYSROOT/usr/lib/
	cd $SDKTARGETSYSROOT/additionial_libs/lib
	cp * $SDKTARGETSYSROOT/lib
	rm -rf $SDKTARGETSYSROOT/additionial_libs
	rm $SDKTARGETSYSROOT/$pcreposix_package_name
    fi
    cd $ROOT_DIR
}

# Function: setup_CURL
# Description: Configures and installs the CURL library.
# Parameters: None
# Return: None
setup_CURL()
{
    echo -e "Entering $DIR_CURL\n" 2>&1 | tee -a $LOG_FILE
    if [  -f "$SYSROOT/lib/pkgconfig/libcurl.pc" ]; then
       echo -e "\e[1;42m COMPILE CURL : SKIPPED \e[0m \n" 2>&1 | tee -a $LOG_FILE
    else
       cd $DIR_CURL
        echo -e "Compiling CURL \n"
        ./configure --host="$TARGET_HOST" --without-ssl --enable-shared >> $LOG_FILE 2>&1
        make install prefix=$SYSROOT >> $LOG_FILE 2>&1
        cp lib/.libs/libcurl.a $SYSROOT/usr/lib/
        ln -sf $SYSROOT/usr/lib/libcurl.a $SYSROOT/usr/lib/libcurl.so.4.7.0
        echo -e "Copying headers for CURL to sysroot path \n" 2>&1 | tee -a $LOG_FILE
        cp -r include/curl $SYSROOT/usr/include
	cp src/curl $SYSROOT/usr/bin
 	cp lib/.libs/libcurl.so.4.7.0 $SYSROOT/usr/lib/
        cd ${ROOT_DIR}
    fi
}

# Function: compile_assimp
# Description: Compiles assimp library and installs it in sysroot.
# Parameters: None
# Return: None
compile_assimp()
{
    echo -e "Checking if assimp is installed in SDK\n"
    echo "$SYSROOT/usr/lib/pkgconfig/assimp.pc"
    if [  -f "$SYSROOT/usr/lib/pkgconfig/assimp.pc" ]; then
	echo -e "\e[1;42m COMPILE assimp : SKIPPED \e[0m \n" 2>&1 | tee -a $LOG_FILE
    else
	rm -rf assimp
	git clone $SRC_ASSIMP >> $LOG_FILE 2>&1
	cd assimp
	git checkout 8f0c6b04b2257a520aaab38421b2e090204b69df  >> $LOG_FILE 2>&1
	rm -rf build
	mkdir build
	cd build 
	cmake .. \
	     -DCMAKE_INSTALL_PREFIX=/usr \
	     -DASSIMP_BUILD_ASSIMP_TOOLS=OFF -DASSIMP_BUILD_TESTS=OFF >> $LOG_FILE 2>&1
        make -j$(nproc) >> $LOG_FILE 2>&1
	$STRIP code/libassimp.so.5.0.0
	DESTDIR=${SYSROOT} make install >> $LOG_FILE 2>&1
	cd ${ROOT_DIR}
    fi
}

# Function: clone_tdk
# Description: Clones the TDK repository from the source.
# Parameters: None
# Return: None
clone_tdk()
{
	if [  ! -d $DIR_TDK ];then
	    git clone $SRC_TDK >> $LOG_FILE 2>&1
	    existing_directory_use=false
	else
	    echo "Compiling using  existing tdkv directory"
	    existing_directory_use=true
	fi
	if [ $? -eq 0 ]; then
	    echo -e "\e[1;42m DOWNLOAD TDK : SUCCESS \e[0m \n" 2>&1 | tee -a $LOG_FILE
	    echo -e "Entering $DIR_TDK \n" 2>&1 | tee -a $LOG_FILE
	    cd $DIR_TDK
	    if ! $existing_directory_use;then
                if [[ $TDK_REVISION != "DEFAULT" ]];then
                    git checkout $TDK_REVISION
	        fi
	    fi
	else
	    echo -e "\e[1;41m DOWNLOAD TDK : FAILURE \e[0m \n" 2>&1 | tee -a $LOG_FILE
	    exit
	fi
}

# Function: clone_and_move
# Description: Clones a repository and moves necessary files to sysroot.
# Parameters: $1 - Repository URL
#             $2 - Revision to checkout
#             $3 - Component name
#             $4 - Library version variable
#             $5 (Optional) - Custom path for headers
# Return: None
clone_and_move()
{
    mkdir -p ${TDK_SOURCE_DIR}/RDK_Source
    cd ${TDK_SOURCE_DIR}/RDK_Source
    repo_url=$1
    HEADER_REVISION=$2
    COMPONENT=$3
    HAL_LIB_VERSION=$4
    header_file_custom_path=$5
    repo_name=$(basename "$repo_url" .git)
    mkdir -p ${SYSROOT}/usr/include
    echo -e "\nCloning $repo_url for $COMPONENT skeleton compilation"
    if [ ! -d ${repo_name}_source ]; then
        git clone "$repo_url" >> $LOG_FILE 2>&1
        if [[ $HEADER_REVISION != "DEFAULT" ]];then
            echo "Checking out $HEADER_REVISION for $repo_name"
            cd $repo_name
            git checkout $HEADER_REVISION >> $LOG_FILE 2>&1
            cd ..
        fi
        mv $repo_name ${repo_name}_source
    else
        echo -e "$repo_url source code already present reusing the same"
    fi
    repo_name=${repo_name}_source
    cd "$repo_name" || exit
    echo -e "Installing $COMPONENT header files in sysroot"
    echo -e "Fetching from $header_file_custom_path"
    cp ${TDK_SOURCE_DIR}/RDK_Source/$repo_name/$header_file_custom_path/*.h ${SYSROOT}/usr/include
    echo -e "Compiling $COMPONENT Skeleton\n"
    cd ${TDK_SOURCE_DIR}/RDK_Libraries/$COMPONENT
    make ${HAL_LIB_VERSION}=${!HAL_LIB_VERSION} >> $LOG_FILE 2>&1
    echo -e "Copying $COMPONENT libs created by skeleton to sysroot"
    mv *.so* $SYSROOT/usr/lib
}

# Function: compile_skeleton_libraries
# Description: Compiles necessary skeleton libraries for various components.
# Parameters: None
# Return: None
compile_skeleton_libraries()
{
    echo -e "Compiling TDK Libraries\n"
    COMPILE_DUMMY_LIBS="Graphics WesterosHal Essos"
    mkdir -p ${TDK_SOURCE_DIR}/RDK_Source
    for COMPONENT in $COMPILE_DUMMY_LIBS; do
        if [[ $COMPONENT == "Graphics" ]];then
            #Installing EGL headers for Essos Compilation
            cd ${TDK_SOURCE_DIR}/RDK_Source
            git clone $SRC_EGL >> $LOG_FILE 2>&1
            repo_name=$(basename "$SRC_EGL" .git)
	    cd $repo_name
	    git checkout c4fd1b8986c6d6d4ae5cd51e65a8bbeb495dfa4e  >> $LOG_FILE 2>&1
            mkdir -p $SYSROOT/usr/include/EGL
            mkdir -p $SYSROOT/usr/include/KHR
	    mkdir -p $SYSROOT/usr/include/GLES2
            cp  ${TDK_SOURCE_DIR}/RDK_Source/$repo_name/interface/khronos/include/EGL/*.h $SYSROOT/usr/include/EGL/
	    cp  -r ${TDK_SOURCE_DIR}/RDK_Source/$repo_name/interface $SYSROOT/usr/include/
            cp  ${TDK_SOURCE_DIR}/RDK_Source/$repo_name/interface/khronos/include/KHR/khrplatform.h $SYSROOT/usr/include/KHR/
	    cp  ${TDK_SOURCE_DIR}/RDK_Source/$repo_name/interface/khronos/include/GLES2/*.h $SYSROOT/usr/include/GLES2
            rm -rf ${TDK_SOURCE_DIR}/RDK_Source/$repo_name
	fi
	if [[ $COMPONENT == "Essos" ]];then
            clone_and_move $SRC_WESTEROS $SRC_WESTEROS_HAL_HEADER_REVISION $COMPONENT "ESSOS_LIB_VERSION" "essos/"
        fi
        if [[ $COMPONENT == "WesterosHal" ]];then
            if [[ $PLATFORM == "BROADCOM" ]];then
                clone_and_move $SRC_WESTEROS $SRC_WESTEROS_HAL_HEADER_REVISION "WesterosHal_BRCM" "WESTEROS_LIB_VERSION" "brcm/westeros-gl"
		cp -r ${TDK_SOURCE_DIR}/RDK_Source/westeros_source/test/brcm-em/include/wayland-egl.h $SYSROOT/usr/include/
            else
                clone_and_move $SRC_WESTEROS $SRC_WESTEROS_HAL_HEADER_REVISION "WesterosHal_DRM" "WESTEROS_LIB_VERSION" "drm/westeros-gl"
		cp -r ${TDK_SOURCE_DIR}/RDK_Source/westeros_source/test/drm-em/include/wayland-egl.h $SYSROOT/usr/include/
            fi
        fi
        if [[ $COMPONENT == "Graphics" ]];then
	    if [ ! -d "${TDK_SOURCE_DIR}/RDK_Source/westeros_source" ];then
                cd ${TDK_SOURCE_DIR}/RDK_Source/
		git clone $SRC_WESTEROS westeros_source >> $LOG_FILE 2>&1
		if [[ $SRC_WESTEROS_HAL_HEADER_REVISION != "DEFAULT" ]];then
		    cd westeros_source
		    git checkout $SRC_WESTEROS_HAL_HEADER_REVISION >> $LOG_FILE 2>&1
		    cd ..
                fi
		cd ${TDK_SOURCE_DIR}/RDK_Libraries/$COMPONENT
            fi
	    if [[ $PLATFORM == "BROADCOM" ]];then
		cp -r ${TDK_SOURCE_DIR}/RDK_Source/westeros_source/test/brcm-em/include/*.h $SYSROOT/usr/include/
	    else
		cp -r ${TDK_SOURCE_DIR}/RDK_Source/westeros_source/test/drm-em/include/*.h $SYSROOT/usr/include/
	    fi
	    cd ${TDK_SOURCE_DIR}/RDK_Libraries/$COMPONENT
            make  >> $LOG_FILE 2>&1
            #find and delete GLESv2 wayland-egl EGL
            mv *.so* $SYSROOT/usr/lib/
	    cd ${TDK_SOURCE_DIR}/RDK_Source/westeros_source/simpleshell/protocol
	    wayland-scanner client-header < simpleshell.xml > simpleshell-client-protocol.h
	    wayland-scanner server-header < simpleshell.xml > simpleshell-server-protocol.h
            wayland-scanner  public-code < simpleshell.xml > simpleshell-protocol.c
	    cp simpleshell-client-protocol.h $SYSROOT/usr/include/
	    cp simpleshell-server-protocol.h $SYSROOT/usr/include/
	    cd ${TDK_SOURCE_DIR}/RDK_Libraries/Westeros_SimpleShell
	    make
	    cp -a lib* $SYSROOT/usr/lib/
	    cd -
	fi
    done
    rm -rf  ${TDK_SOURCE_DIR}/RDK_Source
}

parse_vkmark_bb() {
    local bbfile="$1"

    if [ ! -f "$bbfile" ]; then
        echo "Error: $bbfile not found"
        return 1
    fi

    # Extract SRC_URI git URL
    local repo
    repo=$(grep -E '^SRC_URI\s*=' "$bbfile" \
        | sed -E 's/.*git:\/\/([^;"]+).*/https:\/\/\1/')

    # Extract SRCREV (handles ?= or =)
    local srcrev
    srcrev=$(grep -E '^SRCREV' "$bbfile" \
        | sed -E 's/.*"([^"]+)".*/\1/')

    # Export variables
    SRC_VKMARK="${repo}"
    SRCREV_VKMARK="${srcrev}"

    export SRC_VKMARK
    export SRCREV_VKMARK

    echo "SRC_VKMARK=\"${SRC_VKMARK}\""
    echo "SRCREV_VKMARK=\"${SRCREV_VKMARK}\""
}

compile_vkmark()
{
    echo -e "Compiling vkmark\n"
    cd "$ROOT_DIR"
    rm -rf vkmark

    vkmark_sourceCode_set="FALSE"

    if [[ -z "$PLATFORM" ]];then
	echo "NO PLATFORM is selected for vkmark compilation"
	echo "Setting PLATFORM to RPI4"
	PLATFORM="RPI4"
    fi

    echo "Compiling vkmark for $PLATFORM platform"

    ##################################################
    # Directories used to collect vkmark patches.
    # Patches from meta-rdk-oss-reference are applied
    ##################################################
    VKMARK_REF_PATCHES_DIR="$ROOT_DIR/vkmark_patches_ref"
    rm -rf "$VKMARK_REF_PATCHES_DIR"
    mkdir -p "$VKMARK_REF_PATCHES_DIR"

    ############################################
    # Fetch vkmark recipe + patches from
    # meta-rdk-oss-reference (primary source)
    ############################################

    OSS_REFERENCE_REPO_NAME="${SRC_OSS_REFERENCE##*/}"
    OSS_REFERENCE_REPO_NAME="${OSS_REFERENCE_REPO_NAME%.git}"
    rm -rf "$OSS_REFERENCE_REPO_NAME"
    echo -e "Cloning $SRC_OSS_REFERENCE for vkmark recipe (version $OSS_VERSION)"
    git clone "$SRC_OSS_REFERENCE" >> "$LOG_FILE" 2>&1
    cd "$OSS_REFERENCE_REPO_NAME" || return 1

    if [[ "$OSS_VERSION" != "default" && -n "$OSS_VERSION" ]]; then
        git checkout "$OSS_VERSION" >> "$LOG_FILE" 2>&1
    fi

    vkmark_recipe_path=$(find . -iname vkmark_git.bb | head -n1)
    if [[ -z "$vkmark_recipe_path" ]]; then
        echo -e "\e[1;41m vkmark recipe not found in $OSS_REFERENCE_REPO_NAME - $OSS_VERSION \e[0m" | tee -a "$LOG_FILE"
        cd "$ROOT_DIR"
        rm -rf "$OSS_REFERENCE_REPO_NAME" "$VKMARK_REF_PATCHES_DIR"
        return 1
    fi
    echo "vkmark recipe: $vkmark_recipe_path"

    parse_vkmark_bb "$vkmark_recipe_path"

    ref_bbdir=$(dirname "$vkmark_recipe_path")
    ref_patch_file=$(find "$ref_bbdir" -iname "*.patch" | head -n1)
    if [[ -n "$ref_patch_file" ]]; then
        ref_patches_dir=$(dirname "$ref_patch_file")
        cp "$ref_patches_dir"/*.patch "$VKMARK_REF_PATCHES_DIR"/ 2>/dev/null
        echo "Collected vkmark patches from $OSS_REFERENCE_REPO_NAME"
    fi

    cd "$ROOT_DIR"
    rm -rf "$OSS_REFERENCE_REPO_NAME"

    ############################################
    # Clone Upstream vkmark
    ############################################

    git clone "$SRC_VKMARK" >> "$LOG_FILE" 2>&1
    cd vkmark || return 1
    git checkout "$SRCREV_VKMARK" >> "$LOG_FILE" 2>&1

    ############################################
    # Apply Patches
    ############################################

    apply_patches_from_dir() {
        local patch_dir="$1"
        local source_label="$2"
        shopt -s nullglob
        local patch_list=( "$patch_dir"/*.patch )
        shopt -u nullglob
        if [ ${#patch_list[@]} -gt 0 ]; then
            for p in "${patch_list[@]}"; do
                echo "Applying $(basename "$p") from $source_label"
                patch -p1 < "$p" >> "$LOG_FILE" 2>&1
            done
        fi
    }

    apply_patches_from_dir "$VKMARK_REF_PATCHES_DIR" "$OSS_REFERENCE_REPO_NAME"
    echo "vkmark source code patched"
    rm -rf "$VKMARK_REF_PATCHES_DIR"
    vkmark_sourceCode_set="TRUE"

    ############################################
    # Copy Vulkan headers into sysroot
    ############################################
    if [ $INSTALLED_VULKAN_HEADERS != "TRUE" ];then
        install_vulkan_headers
    fi
 
    ############################################
    # Build
    ############################################

    if [[ "$vkmark_sourceCode_set" == "TRUE" ]]; then

        meson build \
            --buildtype=release \
            --prefix=/usr \
            -Dwayland=true \
            -Dxcb=false \
            -Dkms=false >> "$LOG_FILE" 2>&1

        ninja -C build >> "$LOG_FILE" 2>&1

        vkmark_bin=$(find build -iname vkmark)

        if [[ -n "$vkmark_bin" ]]; then
            echo -e "\e[1;42m VKMARK COMPILATION : SUCCESS \e[0m" | tee -a "$LOG_FILE"

            mkdir -p vkmark_bins/usr/bin
            cp build/src/vkmark vkmark_bins/usr/bin

            mkdir -p vkmark_bins/usr/lib/vkmark
            cp build/src/*.so vkmark_bins/usr/lib/vkmark/
	    #Copy libassimp as well
	    cp $SYSROOT/usr/lib/libassimp.so.5.0.0 vkmark_bins/usr/lib/
	    cd vkmark_bins/usr/lib
	    ln -sf libassimp.so.5.0.0 libassimp.so.5
	    cd ../../..
 
            mkdir -p vkmark_bins/usr/share/vkmark
            cp -r data/models vkmark_bins/usr/share/vkmark/
            cp -r data/shaders vkmark_bins/usr/share/vkmark/
            cp -r data/textures vkmark_bins/usr/share/vkmark/


            cd vkmark_bins
            tar -cjf vkmark_${PLATFORM}.tgz *
            cp vkmark_${PLATFORM}.tgz "$ROOT_DIR"

            cd "$ROOT_DIR"
            rm -rf vkmark
	    vkmark_compiled="TRUE"
        else
            echo -e "\e[1;41m VKMARK COMPILATION : FAILURE \e[0m" | tee -a "$LOG_FILE"
	    exit 1
        fi
    fi
}

############################################
# Copy Vulkan headers into sysroot
############################################
install_vulkan_headers() {
    git clone $SRC_VULKAN_HEADER vulkan_source >> "$LOG_FILE" 2>&1
    cd vulkan_source/
    VAR_VULKAN_VERSION=${PLATFORM}_VULKAN_VERSION
    VULKAN_VERSION="${!VAR_VULKAN_VERSION}"
    VULKAN_VOLK_REQUIRED="false"
    echo "INSTALLING VULKAN HEADERS"
    echo "VULKAN HEADER VERSION OBTAINED as $VULKAN_VERSION"
    case "$VULKAN_VERSION" in
	"1.4.303")
	      vulkan_header_srcrev="6a74a7d65cafa19e38ec116651436cce6efd5b2e"
	      ;;
	"1.4.341")
	      vulkan_header_srcrev="b5c8f996196ba4aa6d8f97e52b5d3b6e70f7e4e2"
	      VULKAN_VOLK_REQUIRED="true"
	      ;;
        "1.3.247")
              vulkan_header_srcrev="95a13d7b7118d3824f0ef236bb0438d9d51f3634"
              ;;
        "1.3.204")
              vulkan_header_srcrev="1dace16d8044758d32736eb59802d171970e9448"
              ;;
        "1.3.296")
              vulkan_header_srcrev="29f979ee5aa58b7b005f805ea8df7a855c39ff37"
              VULKAN_VOLK_REQUIRED="true"
              ;;
                *)
              echo "Unsupported Vulkan version: $VULKAN_VERSION"
              exit 1
              ;;
    esac
    git checkout $vulkan_header_srcrev >> "$LOG_FILE" 2>&1
    if [[ $VULKAN_VERSION == "1.4.303" ]];then
          echo "Vulkan header version is 1.4.303"
	  echo "Adding patch from meta-rdk-oss-reference"
	  git clone https://github.com/rdkcentral/meta-rdk-oss-reference >> "$LOG_FILE" 2>&1
	  cd meta-rdk-oss-reference
	  git checkout $OSS_VERSION >> "$LOG_FILE" 2>&1
	  cp "$(find . -name '0001-Add-operator-eq-and-neq-to-all-handle-classes.patch' -print -quit)" ..
	  cd ..; rm -rf meta-rdk-oss-reference
	  patch -p1 < 0001-Add-operator-eq-and-neq-to-all-handle-classes.patch
	  echo "Patched headers"
    fi

    cp -r include/vulkan $SDKTARGETSYSROOT/usr/include/
    cp -r include/vk_video $SDKTARGETSYSROOT/usr/include/
    mkdir -p $SDKTARGETSYSROOT/usr/share/vulkan/registry
    cp registry/vk.xml $SDKTARGETSYSROOT/usr/share/vulkan/registry/
    cd ..
    rm -rf vulkan_source

    if [ "$VULKAN_VOLK_REQUIRED" == "true" ]; then
         echo "Volk is required , install volk headers in sysroot"
         git clone https://github.com/zeux/volk.git >> "$LOG_FILE" 2>&1
         cd volk
         git checkout 59d26900f53c7621a8ba8ab0e3f18d3bd883fa9a >> "$LOG_FILE" 2>&1
         cp volk.h $SDKTARGETSYSROOT/usr/include/
         cp volk.c $SDKTARGETSYSROOT/usr/include/
         cd ..
         rm -rf volk
    fi
    INSTALLED_VULKAN_HEADERS="TRUE"
}

##########################################################
# vkcube code start
##########################################################

############################################
# 1. Clone vulkan tools
############################################
clone_vulkan_tools() {
    VULKAN_VERSION=$1
    PLATFORM=$2
    rm -rf vulkan_tools_source_$PLATFORM
    git clone https://github.com/KhronosGroup/Vulkan-Tools.git vulkan_tools_source_$PLATFORM >> "$LOG_FILE" 2>&1
    cd vulkan_tools_source_$PLATFORM
    VULKAN_TOOLS_DIR=$(pwd)
    VAR_VULKAN_TOOLS_VERSION=${PLATFORM}_VULKAN_TOOLS_VERSION
    VULKAN_TOOLS_VERSION="${!VAR_VULKAN_TOOLS_VERSION}"
    echo "VULKAN TOOLS VERSION OBTAINED as $VULKAN_TOOLS_VERSION"
    case "$VULKAN_VERSION" in
	"1.4.303")
              vulkan_tools_srcrev="4f965e1de79ba354fff816f1108cc25066847be0"
              ;;
        "1.4.341")
              vulkan_tools_srcrev="48a4bcbdf619e57204783f8c1a04c76c160ddd5b"
              ;;
        "1.3.247")
              vulkan_tools_srcrev="8bb9edd13f5027b6676f5229cb4a1822050b1f36"
              ;;
        "1.3.204")
              vulkan_tools_srcrev="b9a87a24a814e443b1adfc5a6bc2e57243446f6c"
              ;;
        "1.3.296")
              vulkan_tools_srcrev="74dd90abd69f813220b572e1d89c17bc7784972d"
              ;;
                *)
              echo "Unsupported Vulkan version: $VULKAN_VERSION"
              exit 1
              ;;
    esac
    git checkout $vulkan_tools_srcrev >> "$LOG_FILE" 2>&1
    CUBE_FILE="$VULKAN_TOOLS_DIR/cube/cube.c"
}

############################################
# 2. Add struct members
############################################
add_struct_members() {
    sed -i '/uint32_t queue_family_count;/a \
\
     // Duration limiting\
     uint32_t duration_seconds;\
     uint64_t start_time;\
\
     // Performance measurement\
     uint64_t last_fps_time;\
     uint32_t frame_count_for_fps;\
     double current_fps;\
     uint64_t last_cpu_time;\
     uint64_t last_cpu_idle_time;\
     double current_cpu_usage;\
     bool show_performance;' "$CUBE_FILE"
}

############################################
# 3. Add performance helper functions
############################################
add_performance_functions() {

cat << 'EOF' > new_functions.txt
static double total_cpu_percentage = 0;
static double total_time = 0;
static int32_t MIN_FRAMES = 10;
static bool demo_check_duration_expired(struct demo *demo) {
    if (demo->duration_seconds == 0) {
        return false;
    }

    if (demo->start_time == 0) {
        demo->start_time = getTimeInNanoseconds();
        return false;
    }

    uint64_t current_time = getTimeInNanoseconds();
    uint64_t elapsed_ns = current_time - demo->start_time;
    uint64_t duration_ns = (uint64_t)demo->duration_seconds * 1000000000ULL;

    return elapsed_ns >= duration_ns;
}

static void demo_update_fps(struct demo *demo) {
    if (demo->last_fps_time == 0) {
        demo->last_fps_time = getTimeInNanoseconds();
        demo->frame_count_for_fps = 0;
        return;
    }

    demo->frame_count_for_fps++;
    uint64_t current_time = getTimeInNanoseconds();
    uint64_t elapsed_ns = current_time - demo->last_fps_time;

    if (elapsed_ns >= 1000000000ULL) {
        demo->current_fps = (double)demo->frame_count_for_fps / ((double)elapsed_ns / 1000000000.0);
        demo->last_fps_time = current_time;
        demo->frame_count_for_fps = 0;
    }
}

static void demo_update_cpu_usage(struct demo *demo) {
    static uint64_t last_total = 0, last_idle = 0;
    static bool cpu_init = false;
    static uint64_t last_sample_time = 0;

    uint64_t now = getTimeInNanoseconds();

    // 👉 Only sample every 500ms (or 1 sec)
    if (last_sample_time != 0 && (now - last_sample_time) < 500000000ULL) {
        return;
    }
    last_sample_time = now;

    FILE* fp = fopen("/proc/stat", "r");
    if (fp == NULL) {
        demo->current_cpu_usage = 0.0;
        return;
    }

    char line[256];
    if (fgets(line, sizeof(line), fp)) {
        uint64_t user, nice, system, idle, iowait = 0, irq = 0, softirq = 0;

        int fields = sscanf(line, "cpu %llu %llu %llu %llu %llu %llu %llu",
                   &user, &nice, &system, &idle, &iowait, &irq, &softirq);

        if (fields >= 4) {
            uint64_t idle_all = idle + iowait;   // 🔥 IMPORTANT FIX
            uint64_t total = user + nice + system + idle_all + irq + softirq;

            if (cpu_init && total > last_total) {
                uint64_t total_diff = total - last_total;
                uint64_t idle_diff = idle_all - last_idle;

                if (total_diff > 0 && idle_diff <= total_diff) {
                    demo->current_cpu_usage =
                        ((double)(total_diff - idle_diff) / total_diff) * 100.0;
                }
            }

            last_total = total;
            last_idle = idle_all;
            cpu_init = true;
        }
    }

    fclose(fp);
}

static void demo_print_performance(struct demo *demo) {
    if (!demo->show_performance) return;

    static uint64_t last_print_time = 0;
    uint64_t current_time = getTimeInNanoseconds();
    // Wait for 1 second before printing metrics
    if ((current_time - demo->start_time) <= 1000000000ULL) {
       return;
    }
    if (last_print_time == 0 || (current_time - last_print_time) >= 1000000000ULL) {
       double fps = demo->current_fps;
       double cpu = demo->current_cpu_usage;

       if (fps < 0.0) fps = 0.0;
       if (fps > 9999.0) fps = 9999.0;
       if (cpu < 0.0) cpu = 0.0;
       if (cpu > 100.0) cpu = 100.0;

       printf("[VKCube] FPS: %.1f | CPU: %.1f%% | Frame: %d\n",
               fps, cpu, demo->curFrame);
       total_cpu_percentage += cpu;
       total_time++;
       fflush(stdout);
       last_print_time = current_time;
    }


}

static print_average(struct demo *demo) {
    if (!demo->show_performance) return;

    printf("[VKCube] Average FPS : %.1f\n", demo->curFrame/total_time);
    printf("[VKCube] Average CPU usage :  %.1f%%\n", total_cpu_percentage/total_time);
}

EOF

    sed -i '/static void demo_draw(struct demo \*demo) {/e cat new_functions.txt' "$CUBE_FILE"
    rm new_functions.txt
}

############################################
# 4. Hook performance update inside draw
############################################
add_performance_hook() {
    sed -i '/static void demo_draw(struct demo \*demo) {/,/VkResult U_ASSERT_ONLY err;/ {
        /VkResult U_ASSERT_ONLY err;/a \
\
    // Update performance metrics\
    if (demo->show_performance) {\
        demo_update_fps(demo);\
        demo_update_cpu_usage(demo);\
        demo_print_performance(demo);\
    }
}' "$CUBE_FILE"
}

############################################
# 5. Add cleanup print
############################################
add_cleanup_update() {
    #sed -i '/static void demo_cleanup(struct demo \*demo) {/,/uint32_t i;/ s/uint32_t i;/\/\/ Print final newline if performance monitoring was enabled\n    if (demo->show_performance) {\n        printf("\\n");\n        fflush(stdout);\n    }\n\n    uint32_t i;/' "$CUBE_FILE"
    sed -i '/static void demo_cleanup(struct demo \*demo) {/,/uint32_t i;/ s/uint32_t i;/\/\/ Print final newline if performance monitoring was enabled\n    if (demo->show_performance) {\n        print_average(demo);\n        fflush(stdout);\n    }\n    printf("Exiting from application\\n");\n    uint32_t i;/' "$CUBE_FILE"
}

############################################
# 6. Add duration-based exit
############################################
add_duration_exit() {
    sed -i '/VK_USE_PLATFORM_WAYLAND_KHR/,/while (!demo->quit) {/ s/while (!demo->quit) {/while (!demo->quit) {\n        if (demo_check_duration_expired(demo)) {\n            demo->quit = true;\n            break;\n        }/' "$CUBE_FILE"
}

############################################
# 7. Initialize fields
############################################
add_initialization() {
    sed -i '/demo->height = 500;/a \
    demo->duration_seconds = 0;\
    demo->start_time = 0;\
\
    demo->last_fps_time = 0;\
    demo->frame_count_for_fps = 0;\
    demo->current_fps = 0.0;\
    demo->last_cpu_time = 0;\
    demo->last_cpu_idle_time = 0;\
    demo->current_cpu_usage = 0.0;\
    demo->show_performance = false;' "$CUBE_FILE"
}

############################################
# 8. CLI arguments
############################################
add_arguments() {
    sed -i '/if (strcmp(argv\[i\], "--force_errors") == 0) {/i \
        if ((strcmp(argv[i], "--duration") == 0) && (i < argc - 1)) {\
            demo->duration_seconds = atoi(argv[i + 1]);\
            assert(demo->duration_seconds >= 0);\
            i++;\
            continue;\
        }\
        if (strcmp(argv[i], "--fps") == 0) {\
            demo->show_performance = true;\
            continue;\
        }' "$CUBE_FILE"
}

############################################
# 9. Wayland guards
############################################
add_wayland_guards() {
    cd $VULKAN_TOOLS_DIR/
    echo "Adding wayland guards"
    # Add guards around xdg_wm_base check
    local XDG_CHECK_LINE=$(grep -n "if (!demo->xdg_wm_base)" "$CUBE_FILE" | head -1 | cut -d: -f1)
    if [ -n "$XDG_CHECK_LINE" ] && ! grep -q "XDG_WM_BASE_PROTO" "$CUBE_FILE"; then
        local BEFORE_CHECK=$((XDG_CHECK_LINE - 1))
        sed -i "${BEFORE_CHECK}a\\#if defined(XDG_WM_BASE_PROTO)" "$CUBE_FILE"

        # Find the closing brace after exit(1); instead of just exit(1);
        local CLOSING_BRACE_LINE=$(awk "NR>=$XDG_CHECK_LINE && /exit\\(1\\);/ {found=1} found && /^[ ]*}/ {print NR; exit}" "$CUBE_FILE")
        [ -n "$CLOSING_BRACE_LINE" ] && {
            sed -i "${CLOSING_BRACE_LINE}a\\#endif" "$CUBE_FILE"
        }
    fi

    # Add guards around xdg_surface and decoration setup
    local XDG_SURFACE_LINE=$(grep -n "demo->xdg_surface = xdg_wm_base_get_xdg_surface" "$CUBE_FILE" | head -1 | cut -d: -f1)
    if [ -n "$XDG_SURFACE_LINE" ]; then
        local BEFORE_SURFACE=$((XDG_SURFACE_LINE - 1))
        sed -i "${BEFORE_SURFACE}a\\#if defined(XDG_WM_BASE_PROTO)" "$CUBE_FILE"

        # Find wl_surface_commit to place the #endif before it
        local COMMIT_LINE=$(grep -n "wl_surface_commit" "$CUBE_FILE" | head -1 | cut -d: -f1)
        if [ -n "$COMMIT_LINE" ]; then
            local ENDIF_LINE=$((COMMIT_LINE - 1))
            sed -i "${ENDIF_LINE}a\\#endif" "$CUBE_FILE"
        fi
    fi

    #Add wayland guard during cleanup
    sed -i '/#elif defined(VK_USE_PLATFORM_WAYLAND_KHR)/,/wl_registry_destroy/ {
    /wl_seat_destroy/a #if defined(XDG_WM_BASE_PROTO)
    /wl_compositor_destroy/i #endif
    }' $CUBE_FILE
}

############################################
# 10. GENERATE XDG DECORATOR FILES
############################################
generate_wayland_headers_minimal() {
    cd $VULKAN_TOOLS_DIR/cube
    # Find wayland protocols directory (cross-compilation aware)
    local WAYLAND_PROTOCOLS_DIR=""
    if [ -n "$PKG_CONFIG_SYSROOT_DIR" ]; then
        for dir in "$PKG_CONFIG_SYSROOT_DIR/usr/share/wayland-protocols" \
                   "$PKG_CONFIG_SYSROOT_DIR/usr/local/share/wayland-protocols"; do
            [ -d "$dir" ] && { WAYLAND_PROTOCOLS_DIR="$dir"; break; }
        done
    fi

    [ -z "$WAYLAND_PROTOCOLS_DIR" ] && {
        for dir in /usr/share/wayland-protocols /usr/local/share/wayland-protocols; do
            [ -d "$dir" ] && { WAYLAND_PROTOCOLS_DIR="$dir"; break; }
        done
    }

    # Generate headers using wayland-scanner if available
    if command -v wayland-scanner >/dev/null 2>&1 && [ -n "$WAYLAND_PROTOCOLS_DIR" ]; then
        local XDG_SHELL_XML="$WAYLAND_PROTOCOLS_DIR/stable/xdg-shell/xdg-shell.xml"
        local XDG_DECORATION_XML="$WAYLAND_PROTOCOLS_DIR/unstable/xdg-decoration/xdg-decoration-unstable-v1.xml"

        [ -f "$XDG_SHELL_XML" ] && {
            wayland-scanner client-header "$XDG_SHELL_XML" xdg-shell-client-header.h 2>/dev/null
            wayland-scanner private-code "$XDG_SHELL_XML" xdg-shell-protocol.c 2>/dev/null
        }

        [ -f "$XDG_DECORATION_XML" ] && {
            wayland-scanner client-header "$XDG_DECORATION_XML" xdg-decoration-client-header.h 2>/dev/null
            wayland-scanner private-code "$XDG_DECORATION_XML" xdg-decoration-protocol.c 2>/dev/null
        }

        [ -f "xdg-shell-client-header.h" ] && { echo "Generated Wayland headers"; return 0; }
    fi

    echo "Wayland headers not available - wayland-scanner or protocols missing"
    exit 1
}

############################################
# 11. Shader compilation
############################################
compile_shaders() {
    cd $VULKAN_TOOLS_DIR/cube
    # Check if shader .inc files already exist
    [ -f "cube.vert.inc" ] && [ -f "cube.frag.inc" ] && return 0

    # Look for glslangValidator in multiple locations
    local GLSLANG_VALIDATOR=""

    # Check standard paths
    if command -v glslangValidator >/dev/null 2>&1; then
        GLSLANG_VALIDATOR="glslangValidator"
    # Check Vulkan-Tools local glslang directory
    elif [ -f "../glslang/linux/bin/glslangValidator" ]; then
        GLSLANG_VALIDATOR="../glslang/linux/bin/glslangValidator"
    # Check if we can download it
    elif [ -f "../scripts/fetch_glslangvalidator.py" ]; then
        echo "Downloading glslangValidator..."
        setup_glslang_validator
        [ -f "../glslang/linux/bin/glslangValidator" ] && GLSLANG_VALIDATOR="../glslang/linux/bin/glslangValidator"
    fi

    # Compile shaders if we have glslangValidator
    if [ -n "$GLSLANG_VALIDATOR" ]; then
        echo "Compiling shaders with $GLSLANG_VALIDATOR..."
        # Use -x flag to generate C header format directly (same as CMake)
        $GLSLANG_VALIDATOR -V -x -o cube.vert.inc cube.vert 2>/dev/null
        $GLSLANG_VALIDATOR -V -x -o cube.frag.inc cube.frag 2>/dev/null

        [ -f "cube.vert.inc" ] && [ -f "cube.frag.inc" ] && {
            echo "Compiled shaders to .inc files"
            return 0
        }
    fi

    echo "Error: Unable to compile shaders - glslangValidator not available"
    echo "Install glslangValidator or ensure Vulkan-Tools fetch script works"
    exit 1
}

#########################################################
# 12. Setting up glslangValidator for shader compilaltion
#########################################################
setup_glslang_validator() {
    # Navigate to parent directory to run the fetch script
    local ORIG_DIR=$(pwd)
    cd ..

    # Try to determine the correct glslang release name
    local RELEASE_NAME=""
    if uname -s | grep -q "Linux"; then
        RELEASE_NAME="glslang-master-linux-Release.zip"
    elif uname -s | grep -q "Darwin"; then
        RELEASE_NAME="glslang-master-osx-Release.zip"
    else
        echo "Unsupported platform for automatic glslang download"
        cd "$ORIG_DIR"
        exit 1
    fi

    # Try with python3, then python
    if command -v python3 >/dev/null 2>&1; then
        python3 scripts/fetch_glslangvalidator.py "$RELEASE_NAME" 2>/dev/null
    elif command -v python >/dev/null 2>&1; then
        python scripts/fetch_glslangvalidator.py "$RELEASE_NAME" 2>/dev/null
    else
        echo "Python not found - cannot auto-download glslangValidator"
        cd "$ORIG_DIR"
        exit 1
    fi

    cd "$ORIG_DIR"
    echo "Downloaded glslangValidator"
}

###################################################################################
# 13. Patch vkcube 1.4.341 cube.c to run without xdg-shell (Westeros); idempotent
###################################################################################
fix_vkcube_swapchain_gate() {
    local f="${1:?usage: patch_cube_westeros cube.c}"
    [ -f "$f" ] || { echo "no such file: $f" >&2; return 1; }

    if grep -q "WESTEROS_NO_XDG_PATCH" "$f"; then
        echo "already patched: $f"; return 0
    fi
    cp "$f" "$f.orig" || return 1

    sed -i \
      -e '/^static void demo_create_wayland_window/,/wl_surface_commit(demo->window);/{
/wl_surface_commit(demo->window);/i\
#if !defined(XDG_WM_BASE_PROTO)\
    /* WESTEROS_NO_XDG_PATCH: no xdg-shell on Westeros, so no configure event will arrive */\
    demo->xdg_surface_has_been_configured = 1;\
#endif
}' \
      -e 's/^\([[:space:]]*\)xdg_toplevel_destroy(demo->xdg_toplevel);/\1if (demo->xdg_toplevel) xdg_toplevel_destroy(demo->xdg_toplevel);/' \
      -e 's/^\([[:space:]]*\)xdg_surface_destroy(demo->xdg_surface);/\1if (demo->xdg_surface) xdg_surface_destroy(demo->xdg_surface);/' \
      -e 's/^\([[:space:]]*\)xdg_wm_base_destroy(demo->xdg_wm_base);/\1if (demo->xdg_wm_base) xdg_wm_base_destroy(demo->xdg_wm_base);/' \
      -e 's/^\([[:space:]]*\)xdg_toplevel_move(demo->xdg_toplevel,/\1if (demo->xdg_toplevel) xdg_toplevel_move(demo->xdg_toplevel,/' \
      "$f"

    if ! { grep -q "WESTEROS_NO_XDG_PATCH" "$f" \
       && grep -q "if (demo->xdg_toplevel) xdg_toplevel_destroy" "$f"; }; then
        echo "patch failed: patterns did not match in $f; restoring original" >&2
        mv "$f.orig" "$f"; return 1
    fi
}

############################################
# 14. vkcube compilation main function
############################################
compile_vkcube()
{
    if [[ -z "$PLATFORM" ]];then
        echo "NO PLATFORM is selected for vkcube compilation"
        echo "Setting PLATFORM to RPI4"
        PLATFORM="RPI4"
    fi

    echo -e "\nCompiling vkcube for $PLATFORM platform"
    cd $ROOT_DIR
    clone_vulkan_tools $VULKAN_VERSION $PLATFORM
    if [ $INSTALLED_VULKAN_HEADERS != "TRUE" ];then
        install_vulkan_headers
    fi

    add_struct_members
    add_performance_functions
    add_performance_hook
    add_cleanup_update
    add_duration_exit
    add_initialization
    add_arguments
    add_wayland_guards
    generate_wayland_headers_minimal
    compile_shaders
    cd $VULKAN_TOOLS_DIR/cube/
    if [[ $VULKAN_VERSION == "1.4.341" ]]; then
		echo "Adding extra guards for 1.4.341 version"
		fix_vkcube_swapchain_gate cube.c
    fi
    $CC cube.c xdg-shell-protocol.c xdg-decoration-protocol.c -o vkcube     -DVK_USE_PLATFORM_WAYLAND_KHR     -lvulkan -lwayland-client -lpthread -lm >> "$LOG_FILE" 2>&1
    if [ -f $VULKAN_TOOLS_DIR/cube/vkcube ];then
        echo "Binary available in $VULKAN_TOOLS_DIR/cube/vkcube"
		echo -e "\e[1;42m VKCUBE COMPILATION : SUCCESS \e[0m" | tee -a "$LOG_FILE"
		vkcube_compiled="TRUE"
    else
		echo -e "\e[1;41m VKCUBE COMPILATION : FAILURE \e[0m" | tee -a "$LOG_FILE"
	exit 1
    fi
}

##########################################################
# vkcube code end
##########################################################

build_firebolt_native()
{
    if [[ "$ENABLE_FIREBOLT_NATIVE" != "TRUE" ]]; then
        return 0
    fi

    local firebolt_dir="${TDK_SOURCE_DIR}/Firebolt_Native"
    local built_binary="${firebolt_dir}/firebolt-native"
    local artifact_dir="${ROOT_DIR}/.firebolt-native-artifact"

    if [[ -f "${firebolt_dir}/.libs/firebolt-native" ]]; then
        built_binary="${firebolt_dir}/.libs/firebolt-native"
    fi
    if [[ ! -f "${built_binary}" ]]; then
        echo "ERROR: Firebolt Native build did not produce ${built_binary}" >&2
        return 1
    fi

    mkdir -p "${artifact_dir}" || {
        echo "ERROR: could not create Firebolt Native artifact directory ${artifact_dir}" >&2
        return 1
    }
    FIREBOLT_NATIVE_ARTIFACT="${artifact_dir}/firebolt-native"
    if ! cp -p "${built_binary}" "${FIREBOLT_NATIVE_ARTIFACT}"; then
        echo "ERROR: could not save the Firebolt Native build artifact." >&2
        return 1
    fi
    echo "Firebolt Native build complete: ${FIREBOLT_NATIVE_ARTIFACT}"
}

prepare_firebolt_native_deps()
{
    if [[ "$ENABLE_FIREBOLT_NATIVE" != "TRUE" ]]; then
        return 0
    fi

    local utilities_source="${ROOT_DIR}/../fireboltNativeUtilities"
    local sysroot="${SDKTARGETSYSROOT:-$SYSROOT}"
    local temp_dir
    local need_gtest=false
    local need_headers=false

    if ! { compgen -G "${sysroot}/usr/lib/libgtest.*" >/dev/null \
           || compgen -G "${sysroot}/usr/lib64/libgtest.*" >/dev/null; } \
       || [[ ! -f "${sysroot}/usr/include/gtest/gtest.h" ]]; then
        need_gtest=true
    fi
    if [[ ! -f "${sysroot}/usr/include/firebolt/firebolt.h" \
          || ! -f "${sysroot}/usr/include/firebolt/config.h" ]]; then
        need_headers=true
    fi
    if [[ "${need_gtest}" == false && "${need_headers}" == false ]]; then
        return 0
    fi

    if [[ ! -f "${utilities_source}/build-gtest.sh" \
          || ! -f "${utilities_source}/build-firebolt-headers.sh" ]]; then
        echo "ERROR: Firebolt Native dependency scripts not found at ${utilities_source}" >&2
        return 1
    fi
    temp_dir="$(mktemp -d "${ROOT_DIR}/.firebolt-native-deps.XXXXXX")" || {
        echo "ERROR: could not create a temporary Firebolt Native dependency directory." >&2
        return 1
    }
    cp -p "${utilities_source}"/build*.sh "${temp_dir}/" || {
        rm -rf "${temp_dir}"
        return 1
    }

    if [[ "${need_gtest}" == true ]]; then
        echo "Installing GoogleTest into the sysroot for Firebolt Native"
        if ! (cd "${temp_dir}" && bash ./build-gtest.sh) >> "$LOG_FILE" 2>&1; then
            echo "ERROR: GoogleTest build failed (see ${LOG_FILE})." >&2
            rm -rf "${temp_dir}"
            return 1
        fi
    fi
    if [[ "${need_headers}" == true ]]; then
        echo "Installing Firebolt headers into the sysroot for Firebolt Native"
        echo "  firebolt-cpp-client: ${FIREBOLT_CPP_CLIENT:-develop}, firebolt-cpp-transport: ${FIREBOLT_CPP_TRANSPORT:-develop}"
        if ! (cd "${temp_dir}" && FIREBOLT_CPP_CLIENT="${FIREBOLT_CPP_CLIENT:-}" \
                FIREBOLT_CPP_TRANSPORT="${FIREBOLT_CPP_TRANSPORT:-}" \
                bash ./build-firebolt-headers.sh) >> "$LOG_FILE" 2>&1; then
            echo "ERROR: Firebolt headers install failed (see ${LOG_FILE})." >&2
            rm -rf "${temp_dir}"
            return 1
        fi
    fi
    rm -rf "${temp_dir}"
}

generate_firebolt_skeleton()
{
    if [[ "$ENABLE_FIREBOLT_NATIVE" != "TRUE" ]]; then
        return 0
    fi

    local out_dir="${ROOT_DIR}/.firebolt-skeleton"
    local gen_dir="${out_dir}/generated"
    local sysroot="${SDKTARGETSYSROOT:-$SYSROOT}"
    local client_inc="${sysroot}/usr/include"
    local header="${client_inc}/firebolt/firebolt.h"
    local config_h_in="${client_inc}/firebolt/config.h.in"
    local soname="${FIREBOLT_SONAME:-libFireboltClient.so.0}"
    local instance_re='static[[:space:]]+.*Instance[[:space:]]*\([[:space:]]*\)[[:space:]]*;'
    local accessor_class accessor_ns

    if [[ ! -f "${header}" ]]; then
        echo "ERROR: Firebolt headers not found at ${header}" >&2
        return 1
    fi
    if ! grep -Eq "${instance_re}" "${header}"; then
        echo "ERROR: no 'static ... Instance();' declaration found in ${header}" >&2
        return 1
    fi

    rm -rf "${out_dir}"
    mkdir -p "${gen_dir}/firebolt" || return 1

    cat > "${gen_dir}/firebolt/client_export.h" <<'EOF'
#ifndef FIREBOLTCLIENT_EXPORT_H
#define FIREBOLTCLIENT_EXPORT_H

#ifdef FIREBOLTCLIENT_STATIC_DEFINE
#  define FIREBOLTCLIENT_EXPORT
#  define FIREBOLTCLIENT_NO_EXPORT
#else
#  ifndef FIREBOLTCLIENT_EXPORT
#    define FIREBOLTCLIENT_EXPORT __attribute__((visibility("default")))
#  endif
#  ifndef FIREBOLTCLIENT_NO_EXPORT
#    define FIREBOLTCLIENT_NO_EXPORT __attribute__((visibility("hidden")))
#  endif
#endif

#ifndef FIREBOLTCLIENT_DEPRECATED
#  define FIREBOLTCLIENT_DEPRECATED __attribute__ ((__deprecated__))
#endif

#ifndef FIREBOLTCLIENT_DEPRECATED_EXPORT
#  define FIREBOLTCLIENT_DEPRECATED_EXPORT FIREBOLTCLIENT_EXPORT FIREBOLTCLIENT_DEPRECATED
#endif

#ifndef FIREBOLTCLIENT_DEPRECATED_NO_EXPORT
#  define FIREBOLTCLIENT_DEPRECATED_NO_EXPORT FIREBOLTCLIENT_NO_EXPORT FIREBOLTCLIENT_DEPRECATED
#endif

#endif /* FIREBOLTCLIENT_EXPORT_H */
EOF

    if [[ -f "${config_h_in}" ]]; then
        sed 's/@FIREBOLT_LEGACY_RPC_V1@/false/g' "${config_h_in}" > "${gen_dir}/firebolt/config.h"
    elif [[ ! -f "${client_inc}/firebolt/config.h" ]]; then
        echo "ERROR: neither ${config_h_in} nor ${client_inc}/firebolt/config.h found." >&2
        return 1
    fi

    accessor_class="$(awk -v re="${instance_re}" '
        /(^|[^A-Za-z0-9_])(class|struct)[[:space:]]/ {
            line = $0
            sub(/.*(class|struct)[[:space:]]+/, "", line)
            sub(/[{:;].*$/, "", line)
            gsub(/[[:space:]]+$/, "", line)
            n = split(line, toks, /[[:space:]]+/)
            if (n >= 1 && toks[n] != "") last = toks[n]
        }
        $0 ~ re { print last; exit }
    ' "${header}" 2>/dev/null)"

    accessor_ns="$(awk -v re="${instance_re}" '
        match($0, /namespace[[:space:]]+[A-Za-z_][A-Za-z0-9_]*/) {
            n = substr($0, RSTART, RLENGTH)
            sub(/namespace[[:space:]]+/, "", n)
            ns = (ns == "") ? n : ns "::" n
        }
        $0 ~ re { print ns; exit }
    ' "${header}" 2>/dev/null)"

    accessor_class="${accessor_class:-IFireboltAccessor}"
    accessor_ns="${accessor_ns:-Firebolt}"

    cat > "${out_dir}/firebolt_client_skeleton.cpp" <<EOF
#include <firebolt/firebolt.h>
#include <cstdlib>

namespace ${accessor_ns}
{
decltype(${accessor_class}::Instance()) ${accessor_class}::Instance()
{
    std::abort();
}
} // namespace ${accessor_ns}
EOF

    if ! ${CXX:-g++} -std=c++17 -fPIC -O2 -Wno-psabi \
        -I"${gen_dir}" -I"${client_inc}" \
        -shared -Wl,-soname,"${soname}" \
        "${out_dir}/firebolt_client_skeleton.cpp" \
        -o "${out_dir}/${soname}" >> "$LOG_FILE" 2>&1; then
        echo "ERROR: Firebolt skeleton library build failed (see ${LOG_FILE})." >&2
        return 1
    fi
    ln -sf "${soname}" "${out_dir}/libFireboltClient.so"

    mkdir -p "${sysroot}/usr/lib" "${client_inc}/firebolt" || return 1
    if ! cp -p "${out_dir}/${soname}" "${sysroot}/usr/lib/" \
        || ! ln -sf "${soname}" "${sysroot}/usr/lib/libFireboltClient.so" \
        || ! cp -p "${gen_dir}/firebolt/client_export.h" "${client_inc}/firebolt/"; then
        echo "ERROR: could not install the Firebolt skeleton into ${sysroot}." >&2
        return 1
    fi
    if [[ -f "${gen_dir}/firebolt/config.h" && ! -f "${client_inc}/firebolt/config.h" ]]; then
        cp -p "${gen_dir}/firebolt/config.h" "${client_inc}/firebolt/" || return 1
    fi
    rm -rf "${out_dir}"
    echo "Installed Firebolt skeleton ${soname} into ${sysroot}/usr/lib"
}

compile_tdkv()
{
    echo -e "Configuring TDK with toolchain \n"
    echo -e "TDK_SOURCE_DIR : $TDK_SOURCE_DIR"
    cd "$TDK_SOURCE_DIR"
    PATH="/usr/bin:/bin" autoreconf -i >> "$LOG_FILE" 2>&1
    CONF_OPTIONS=(--enable-npvsPackage --enable-tdkgraphics --enable-firebolt-native)
    echo "Configured options: ${CONF_OPTIONS[*]}"
    ./configure "${CONF_OPTIONS[@]}" --host="$TARGET_HOST" --prefix=/usr --with-sysroot="$SYSROOT" >> $LOG_FILE 2>&1
    echo -e "Compiling TDK \n"
    make >> $LOG_FILE 2>&1
    if [ $? -eq 0 ]; then
        echo -e "\e[1;42m COMPILE TDKV : SUCCESS \e[0m \n" 2>&1 | tee -a $LOG_FILE
    else
        echo -e "\e[1;41m COMPILE TDKV : FAILURE \e[0m \n" 2>&1 | tee -a $LOG_FILE
        exit
    fi
    cd ../
}

pack_tdkv()
{
    echo -e "Pack all required tdk libs and bins\n" 2>&1 | tee -a $LOG_FILE
    cd $ROOT_DIR
    mkdir -p TDK_Package/usr/lib
    mkdir -p TDK_Package/usr/bin
    if [[ "$ENABLE_FIREBOLT_NATIVE" == "TRUE" ]]; then
        if [[ -z "$FIREBOLT_NATIVE_ARTIFACT" || ! -f "$FIREBOLT_NATIVE_ARTIFACT" ]]; then
            echo "ERROR: Firebolt Native was enabled but its build artifact is missing." >&2
            return 1
        fi
        if ! mkdir -p TDK_Package/opt \
            || ! cp -p "$FIREBOLT_NATIVE_ARTIFACT" TDK_Package/opt/firebolt-native \
            || ! chmod 0755 TDK_Package/opt/firebolt-native; then
            echo "ERROR: could not add Firebolt Native to TDK_Package/opt." >&2
            return 1
        fi
        echo "Firebolt Native binary packaged at TDK_Package/opt/firebolt-native"
    fi
    if [ -f "icrypto_bins.tar.gz" ];then
	echo -e "iCrypto test binaries found"
	cp icrypto_bins.tar.gz TDK_Package/usr/bin
	cd TDK_Package/usr/bin
	tar -xvf icrypto_bins.tar.gz >> $LOG_FILE 2>&1
	rm icrypto_bins.tar.gz
	cd $ROOT_DIR
    fi
    if ls waymetric_* 1>/dev/null 2>&1;then
        echo -e "Waymetric binary is found"
        if [[ $PLATFORM == "AMLOGIC" ]];then
            cp waymetric_aml TDK_Package/usr/bin
            cd TDK_Package/usr/bin
            mv waymetric_aml waymetric
            chmod +x waymetric
            echo -e "Waymetric binary is copied"
            cd $ROOT_DIR
        fi
        if [[ $PLATFORM == "BROADCOM" ]];then
            cp waymetric_bcm TDK_Package/usr/bin
            cd TDK_Package/usr/bin
            mv waymetric_bcm waymetric
            chmod +x waymetric
            echo -e "Waymetric binary is copied"
            cd $ROOT_DIR
        fi
        if [[ $PLATFORM == "REALTEK" ]];then
            cp waymetric_rtk TDK_Package/usr/bin
            cd TDK_Package/usr/bin
            mv waymetric_rtk waymetric
            chmod +x waymetric
            echo -e "Waymetric binary is copied"
            cd $ROOT_DIR
        fi
    fi
    if [[ $vkmark_compiled == "TRUE" ]];then
	echo "Copying vkmark"
	cp $ROOT_DIR/vkmark_$PLATFORM.tgz TDK_Package/
	cd TDK_Package/
	tar -xvf vkmark_$PLATFORM.tgz >> $LOG_FILE 2>&1
	rm vkmark_$PLATFORM.tgz
	cd $ROOT_DIR
	rm vkmark_$PLATFORM.tgz
    fi
    if [[ $vkcube_compiled == "TRUE" ]];then
	echo "Copying vkcube"
	cp $VULKAN_TOOLS_DIR/cube/vkcube $ROOT_DIR/TDK_Package/usr/bin
	rm -rf $VULKAN_TOOLS_DIR
    fi
    cd "$DIR_TDK"
    cp -av ../json_temp/* ../TDK_Package/usr/lib/ >> $LOG_FILE 2>&1
    mkdir -p ../TDK_Package/opt/TDK
    rm -rf ../TDK_Package/var/TDK
    cp MediaPipelineTests_stub/tdk_mediapipelinetests ../TDK_Package/usr/bin/
    cp MediaPipelineTests_stub/tdk_mediapipelinetests_trickplay ../TDK_Package/usr/bin/
    cp Graphics_TestApplications/Essos_TDKTestApp ../TDK_Package/usr/bin
    cp Graphics_TestApplications/.libs/Westeros_TDKTestApp ../TDK_Package/usr/bin
    cp scripts/RunGraphicsTDKTest.sh ../TDK_Package/opt/TDK
    cp Graphics_TestApplications/tiles_benchmark ../TDK_Package/usr/bin
    cp Graphics_TestApplications/motion_benchmark ../TDK_Package/usr/bin
    cp Graphics_TestApplications/vkmultithread ../TDK_Package/usr/bin
    cp Graphics_TestApplications/oglmultithread ../TDK_Package/usr/bin
    cp Graphics_TestApplications/vkoverlay ../TDK_Package/usr/bin
    cp Graphics_TestApplications/ogloverlay ../TDK_Package/usr/bin

    shaders="$(find $ROOT_DIR -iname shaders.tgz)"
    if [ -z "$shaders" ]; then
        echo -e "shaders.tgz not found"
        exit 1
    fi
    cp "$shaders" ../TDK_Package/opt/TDK
    cd ../TDK_Package/opt/TDK
    tar -xf shaders.tgz
    rm shaders.tgz
    cd "$TDK_SOURCE_DIR"

    ## NOTE : REMOVE THIS IN CASE TDK AGENT ENABLED COMPONENT IS COMPILED AS PART OF TDK PACKAGE
    touch ../TDK_Package/opt/TDK/.no_tdk_agent

    if [ $SKIP_PLATFORM != "TRUE" ];then
	cd ../
        SRC_PLATFORM_VAR="SRC_PLATFORM_${PLATFORM}"
        SRC_PLATFORM=${!SRC_PLATFORM_VAR}
        platform_repo="${PLATFORM}_platform_repo"
        if [  ! -d $platform_repo  ];then
            git clone $SRC_PLATFORM $platform_repo >> $LOG_FILE 2>&1
        else
            echo "Packaging  using  existing $platform_repo  directory"
        fi
        cd $platform_repo

        if [ $IMAGE_TYPE == "VENDOR" ];then
            #Copy curl into package as Vendor build doesn't have curl
	    #cp ${SYSROOT}/usr/bin/curl ../TDK_Package/usr/bin
	    #cp ${SYSROOT}/usr/lib/libcurl* ../TDK_Package/usr/lib

	    #Add udhcpc command to make ip up
	    StartTDK_path="$(find . -type f -name StartTDK.sh)"
	    if  ! grep -q "udhcpc" $StartTDK_path;then
                echo "Adding udhcpc command in StartTDK.sh"
                sed -i '/export TDK_PATH=\/opt\/TDK/i \if [[ ! `ifconfig  eth0 | grep inet | awk "{print $2}" | head -n1 | cut -d : -f 2` ]];then \n     ifconfig eth0\n     udhcpc -i eth0\n     ifconfig eth0\nfi' $StartTDK_path
            fi
            if ! grep -q START_WESTEROS "$StartTDK_path";then
                echo "Adding START_WESTEROS"
                sed -i '/export TDK_PATH=\/opt\/TDK/i \export START_WESTEROS=1' $StartTDK_path
            fi
        fi

        scripts_path="$(dirname "$(find . -type f -name StartTDK.sh)")"
        echo "Copying only TDK.env"
        cp "$scripts_path/TDK.env" ../TDK_Package/opt/TDK/
        cd ..
    else
	PLATFORM=""
	echo "PLATFORM configuration skipped"
    fi

    cd "$ROOT_DIR"

    system_date=$(date)
    formatted_date=$(echo "$system_date" | awk '{ printf "%02d%02d%04d_%02d%02d%02d\n", $3, (index("JanFebMarAprMayJunJulAugSepOctNovDec", $2)+2)/3, $6, substr($4,1,2), substr($4,4,2), substr($4,7,2) }')

    if [ -z $PLATFORM ];then
	PACKAGE_NAME="Generic_TDK_Package_${formatted_date}.tar.gz"
    else
	PACKAGE_NAME="TDK_Package_${PLATFORM}_${formatted_date}.tar.gz"
    fi
    tar -cvzf $PACKAGE_NAME -C TDK_Package . >> $LOG_FILE 2>&1
    if [ $? -eq 0 ]; then
        echo -e "\e[1;42m PACK TDK : SUCCESS \e[0m \n" 2>&1 | tee -a $LOG_FILE
    else
        echo -e "\e[1;41m PACK TDK : FAILURE \e[0m \n" 2>&1 | tee -a $LOG_FILE
    fi
    rm -rf TDK_Package

}

# Function: sleep_bar
# Description: Displays a progress bar for time-based delays.
# Parameters: None
# Return: None
sleep_bar()
{
   total_duration=1
   num_iterations=100
   delay=$(echo "scale=3; $total_duration / $num_iterations" | bc)  # Calculate delay in seconds with 3 decimal places

   for ((i=0; i<num_iterations; i++)); do
       printf "-"
       sleep $delay
   done
echo 
}

# Function: cleanup
# Description: Cleans up temporary files and directories before exiting.
# Parameters: None
# Return: None
cleanup()
{
    echo -e "Removing all the directories before exiting\n" 2>&1 | tee -a $LOG_FILE
    cd $ROOT_DIR
    cd -
    rm -rf $ROOT_DIR/$DIR_TDK/temp
    rm -rf $ROOT_DIR/$DIR_TDK/RDK_Source
    rm -rf "$ROOT_DIR/.firebolt-native-artifact" "$ROOT_DIR/.firebolt-skeleton" \
        "$ROOT_DIR"/.firebolt-native-deps.*
    if [ $? -eq 0 ]; then
        echo -e "\e[1;42m REMOVE SOURCE CODE : SUCCESS \e[0m \n" 2>&1 | tee -a $LOG_FILE
    else
        echo -e "\e[1;41m REMOVE SOURCE CODE : FAILURE \e[0m \n" 2>&1 | tee -a $LOG_FILE
    fi
}

# Function: exit_cleanup
# Description: Handles cleanup on script exit and prints appropriate messages.
# Parameters: $1 - Optional signal that caused exit
# Return: None
exit_cleanup()
{
    exit_status=$?
    local exit_signal="$1"
    if [ -n "$exit_signal" ]; then
	echo -e "\n\e[1;31m ABORTED BY USER\e[0m \n" 2>&1 | tee -a $LOG_FILE
    elif [ $exit_status -ne 0 ]; then
        echo -e "\e[1;41m COMPILING TDK IS ABORTED \e[0m \n" 2>&1 | tee -a $LOG_FILE
        echo -e "Please check \e[1;31m$LOG_FILE \e[0mfor more information \n"
    else
	echo -e "\e[1;42m TDK HAS BEEN COMPILED AND PACKED SUCCESSFULLY \e[0m \n" 2>&1 | tee -a $LOG_FILE
	echo -e "Please check of \e[1;31m$PACKAGE_NAME\e[0m in the folder\n" 2>&1 | tee -a $LOG_FILE
	echo -e "Please check \e[1;31m$LOG_FILE \e[0mfor more information \n"
    fi
    cleanup
}

trap exit_cleanup EXIT
trap 'exit_cleanup SIGINT; kill -INT $$' INT
set -e

sleep_bar
download_source_code
sleep_bar
install_sdk
sleep_bar
compile_JSONCPP
sleep_bar
setup_CURL
sleep_bar
compile_TINYXML2
sleep_bar
update_m4
compile_XKBCOMMON
sleep_bar
compile_assimp
sleep_bar
install_packages
sleep_bar
clone_tdk
compile_skeleton_libraries
compile_vkmark
sleep_bar
compile_vkcube
sleep_bar
prepare_firebolt_native_deps || exit 1
generate_firebolt_skeleton || exit 1
compile_tdkv
if [[ "$ENABLE_FIREBOLT_NATIVE" == "TRUE" ]]; then
    build_firebolt_native || exit 1
fi
sleep_bar
pack_tdkv
sleep_bar
