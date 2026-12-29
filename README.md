# `Loop and Learn`: lnl-scripts

## Introduction

These scripts simplify some tasks for building *Loop*, *Trio* and other DIY code from the GitHub repositories.

The code that these scripts help you download, build or modify is provided as open source (OS), and it is your responsibility to review the code and understand how each app works. This code is experimental and intended for testing, research, and educational purposes; it is not approved for therapy. Patches or customizations are even more experimental. You take full responsibility for building and running an OS app, and you do so at your own risk.

* [*Loop* Users](#loop-users)
* [*Trio* Users](#trio-users)
* [Individual Scripts](#individual-scripts)
* [Build a Custom Branch](#build-a-custom-branch)
* [Upload to TestFlight](#upload-to-testflight)
* [Developer Tips](#developer-tips)
* [Other Apps?](#other-apps)

### *Loop* Users

Users of the *Loop* app should use the [Build Select Script](#loop-build-select-script). This script has a menu for users to choose the option they want.

* Script returns to top-menu after each option completes
* All Build scripts include automatic signing

The **Build Select Script** provides these options:

1. Build *Loop*
2. Build Related Apps
3. Maintenance Utilities
4. Customization Select

The `Build Loop` option offers your choice of the released (main) or development (dev) version of the *Loop* app.

The `Build Related Apps` option includes *LoopFollow*, *LoopCaregiver* and *xDrip4iOS*.

The `Maintenance Utilities` option includes `Delete Old Downloads` as well as other Xcode clean-up options.

The `Customization Select` option runs the Customization Select script, which is used to customize the *Loop* app.

In addition to selecting options from the top-menu of **BuildSelectScript**, each of the [individual scripts can be run directly](#individual-scripts).

### *Trio* Users

Users of the *Trio* app should use the [*Trio* Build Select Script](#trio-build-select-script). This script has a menu for users to choose the option they want.

* Script returns to top-menu after each option completes
* All Build scripts include automatic signing

The **Trio Build Select Script** provides these options:

1. Build *Trio*
2. Build Related Apps
3. Maintenance Utilities

The `Build Trio` option offers your choice of the released (main) or development (dev) version of *Trio*.

The `Build Related Apps` option includes *LoopFollow* and *xDrip4iOS*.

The `Maintenance Utilities` option includes `Delete Old Downloads` as well as other Xcode clean-up options.

In addition to selecting options from the top-menu of **TrioBuildSelectScript**, each of the [individual scripts can be run directly](#individual-scripts).

### `main` Branch

Note: the commands in the README are for the main branch of the scripts. If you are a developer or tester using a different branch, please read [Developer Tips](#developer-tips).

## *Loop* Build Select Script

This script is documented in

* [LnL: Build Select Script](https://www.loopandlearn.org/build-select)
* [*LoopDocs*: Build Select Script](https://loopkit.github.io/loopdocs/build/step14/#download-loop)

### Command to Execute Build Select Script

1. Open Terminal
2. Copy/Paste this code into Terminal (use copy icon, bottom right): 

```
/bin/bash -c "$(curl -fsSL \
  https://raw.githubusercontent.com/loopandlearn/lnl-scripts/main/BuildSelectScript.sh)"
```

3. Enter and follow prompts

## *Trio* Build Select Script

This script is documented in

* [*TrioDocs*](https://triodocs.org)

The direct link (subject to change) is:

* [*TrioDocs*: Build *Trio* with Script](https://triodocs.org/install/build/mac/build/)

### Command to Execute Build Select Script

1. Open Terminal
2. Copy/Paste this code into Terminal (use copy icon, bottom right): 

```
/bin/bash -c "$(curl -fsSL \
  https://raw.githubusercontent.com/loopandlearn/lnl-scripts/main/TrioBuildSelectScript.sh)"
```

3. Enter and follow prompts

## Individual Scripts

Individual scripts can be run directly with the commands listed below.

1. Open Terminal
2. Copy/Paste selected code into Terminal (use copy icon, bottom right):
3. Enter and follow prompts

#### Scripts included in BuildSelectScript or TrioBuildSelectScript

Use these commands to run a script directly instead of selecting it using the menu options in the Build Select Script.

#### BuildLoop

This builds the released or development version of *Loop*; you can choose the `main` or `dev` branch.

```
/bin/bash -c "$(curl -fsSL \
  https://raw.githubusercontent.com/loopandlearn/lnl-scripts/main/BuildLoop.sh)"
```

#### BuildLoopFollow

```
/bin/bash -c "$(curl -fsSL \
  https://raw.githubusercontent.com/loopandlearn/lnl-scripts/main/BuildLoopFollow.sh)"
```

#### BuildLoopCaregiver

```
/bin/bash -c "$(curl -fsSL \
  https://raw.githubusercontent.com/loopandlearn/lnl-scripts/main/BuildLoopCaregiver.sh)"
```

#### BuildTrio

```
/bin/bash -c "$(curl -fsSL \
  https://raw.githubusercontent.com/loopandlearn/lnl-scripts/main/BuildTrio.sh)"
```

#### BuildxDrip4iOS

```
/bin/bash -c "$(curl -fsSL \
  https://raw.githubusercontent.com/loopandlearn/lnl-scripts/main/BuildxDrip4iOS.sh)"
```

#### BuildWithSecrets

This builds *Loop*, *Trio* or *LoopFollow* with fastlane and the six secrets of the GitHub Browser Build, and uploads it to TestFlight. See [Build with Six Secrets](#build-with-six-secrets).

```
/bin/bash -c "$(curl -fsSL \
  https://raw.githubusercontent.com/loopandlearn/lnl-scripts/main/BuildWithSecrets.sh)"
```

#### CustomizationSelect

Patches or customizations are even more experimental than the released version of *Loop*. It is your responsibility to understand the changes made to the *Loop* code when you apply, remove or update one of these customizations. Review the documentation: [CustomizationSelect](https://www.loopandlearn.org/build-select/#customization-select).


```
/bin/bash -c "$(curl -fsSL \
  https://raw.githubusercontent.com/loopandlearn/lnl-scripts/main/CustomizationSelect.sh)"
```

#### DeleteOldDownloads

```
/bin/bash -c "$(curl -fsSL \
  https://raw.githubusercontent.com/loopandlearn/lnl-scripts/main/DeleteOldDownloads.sh)"
```

## Build a Custom Branch

In addition to building a particular app with one or more options for the branch to be used, all the `Build` scripts will build a custom branch when called with a particular syntax.

**Instructions for a custom branch:**

* Add ` - branch_name` to the end of the command below
* There must be a space after the ending quote followed by hyphen, another space and then the branch name
* This bypasses the menu and downloads the desired branch from for the app 

The example below is for `BuildLoop` but the same method works for all the `Build` scripts. You cannot just copy and paste this command. You must edit it first.

```
/bin/bash -c "$(curl -fsSL \
  https://raw.githubusercontent.com/loopandlearn/lnl-scripts/main/BuildLoop.sh)" - put_desired_branch_name_here
```

## Upload to TestFlight

The `BuildLoop`, `BuildTrio`, `BuildLoopFollow`, `BuildLoopCaregiver` and `BuildxDrip4iOS` scripts end with a choice between `Open Xcode` and `Upload to TestFlight`. The `CustomizationSelect` menu has the same two choices for *Loop* after you apply customizations.

With `Upload to TestFlight`, the script builds the app on your Mac and uploads it to TestFlight. You then install the app on the phone with the TestFlight app instead of connecting the phone to the Mac. This requires a paid Apple Developer account, and TestFlight builds expire after 90 days.

* The first time you upload an app that is not yet in App Store Connect, the script opens the build in the Xcode Organizer and explains how to let Xcode create the app record and finish the upload. If you already build the app with GitHub Browser Build, the app record exists and this step is skipped.
* Xcode sets the build number, so builds from the script and from GitHub Browser Build can be used for the same app.
* The first time, set up an internal TestFlight group for the app: [*LoopDocs*: Configure TestFlight Group](https://loopkit.github.io/loopdocs/browser/tf-users/#configure-testflight-group-for-the-app). The steps are the same for every app.
* Install the app on the phone: [*LoopDocs*: Install with TestFlight](https://loopkit.github.io/loopdocs/browser/phone-install/)

## Build with Six Secrets

`Build with Six Secrets` in the Build Select Scripts, or the `BuildWithSecrets` script, builds the app on your Mac with fastlane and uploads it to TestFlight with the same six secrets as GitHub Browser Build: `TEAMID`, `FASTLANE_KEY_ID`, `FASTLANE_ISSUER_ID`, `FASTLANE_KEY`, `GH_PAT` and `MATCH_PASSWORD`. Certificates and build numbers are shared with your browser builds. The script builds the default branch of your fork of the app, the same code the browser build builds, and nothing else.

* The script checks that Xcode, Ruby 3.3 or newer and Bundler are installed, then checks each secret as you enter it. The GitHub account that has `Match-Secrets` is found from `GH_PAT`.
* If you have only `GH_PAT`, with the scopes `repo` and `workflow`, choose `I have only GH_PAT` and the script reads the other five from your fork, or from the organization that has it. It asks first, then adds a temporary branch to the fork with a workflow that encrypts the secrets with a key made for that reading, which only the script on your Mac can open. The branch and the workflow run are deleted afterwards. The script asks for any secret the fork does not have. Do this only with your own account, or when the owner has asked you to.
* The secrets are kept until the script ends, so you can build several apps with them. They can also be saved in the login keychain on the Mac, under `lnl-build-secrets`; when you build for someone else, enter their secrets and do not save them. The script can delete the saved secrets.
* When the signing file in the Downloads folder has another Team ID, the script sets it to `TEAMID` during the build and changes it back afterwards.
* The certificate is imported into a keychain made for the build, which is deleted when the build is done. The app is signed without macOS asking for permission, and the certificate is not added to the login keychain.
* The fork must be in the GitHub account or organization that has `Match-Secrets`, as for the browser build. The script lists the apps you have a fork of: *Loop* (`LoopWorkspace`), *Trio*, *LoopFollow* and the second and third *LoopFollow*, with the apps already in your App Store Connect account first. For an app that is not there yet, the script adds the identifiers and explains how to create the app.
* The display name of *LoopFollow* is the one in `LoopFollowDisplayNameConfig.xcconfig` in the fork, as in the browser build. The display name file in the Downloads folder is not used.
* If the fork is behind the app it was forked from, the script can sync it, as Sync fork does on GitHub, before it builds.
* The customizations in the Customize step of the build workflow in the fork are applied before the build, so the app is the same as the one the browser build makes: the patch files in the `patches` folder, the customizations from the Customization Select script and the patches downloaded from GitHub. The script lists them first and you can build without them. Other commands in the Customize step are listed but not run. If a customization cannot be applied the script stops, as the browser build does.
* The repository variables of the fork, or of its organization, are used as in the browser build. With `ENABLE_NUKE_CERTS` set to `true`, a distribution certificate that has expired or is missing is replaced without asking; when it is not set the script asks first. With `FORCE_NUKE_CERTS` set to `true`, the certificate is replaced in every build. With `DEV_BRANCH_WARNING_DISABLED` set to `true`, *Trio* is built without the startup warning for branches other than main.
* After an upload you can build another app with the same secrets.

## Developer Tips


When these scripts are being modified and tested, the developers will be working in a feature or development (dev) branch. In addition, they can use some special flags to simplify and speed up testing.

In order to test with a different branch, first configure that branch in Terminal with the export command. If using a branch other than dev, then modify the command with that branch name:

```
export SCRIPT_BRANCH=dev
```

Then for all commands found earlier in this README, replace the word main with $SCRIPT_BRANCH.

When testing locally, there are other test variables you can configure. Be sure to read these two files:
* `custom_config.sh`
* `clear_custom_config.sh`

### Inlining Scripts

This project uses a script inlining system to generate executable scripts from source files. The source files for each script are located in the src directory, and the generated scripts are output to the root directory. All inline scripts are in the inline_functions folder.

To modify a script, simply edit the corresponding source file in the src directory, and then run the build script (`./build.sh`) to regenerate all the scripts. The build script will inline any required files and generate the final executable scripts. By adding an argument after `./build.sh`, you can limit the rebuild to the indicated script.

To test a script during development, this command is helpful (example shown is for CustomatizationScript, but works for any script.)

1. Modify `src/CustomizationScript.sh`
1. Execute this command to rebuild and execute:
  * `./build.sh CustomizationScript.sh && ./CustomizationScript.sh`

Note that the build system uses special comments to indicate which files should be inlined. Any line in a script that starts with #!inline will be replaced with the contents of the specified file. The build system will inline files up to a maximum depth of 10, to prevent infinite recursion.

To learn more about the inlining process and how it works, please see the comments in the `build.sh` script.

### Environment Variable

The available environment variables used by the scripts are set using the `export` command and cleared with the `unset` command.

Once you use an export command, that environment variable stays set in that Terminal and will be used by the script. 

* You can use the unset command to stay in the same Terminal
* You can use CMD-N while in any Terminal window to open a new Terminal window, then switch to the new window

### Old Repository

Initially, these scripts were developed under a personal GitHub account: `loopnlearn`.

In 2022, we configured the GitHub organization account `loopandlearn`.

* All new development happens in the [loopandlearn](https://github.com/loopandlearn) organization
* As a courtesy to folks who find old links that refer to loopnlearn loopbuildscripts, that repository is kept up to date with the [loopandlearn lnl-scripts](https://github.com/loopandlearn/lnl-scripts) repository

## Other Apps?

Several apps are no longer found in lnl-scripts.

* The *GlucoseDirect* CGM app owner is no longer providing updates
    * *Trio* has removed *GlucoseDirect* as a CGM option
    * `Loop and Learn` provides customization support to add other CGM to the *Loop* app and *GlucoseDirect* is no longer provided as an option
    
* *iAPS*
    * The script to build *iAPS* has been removed because that app is not among those supported by the Loop and Learn team
