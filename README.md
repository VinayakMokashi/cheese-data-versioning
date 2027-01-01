# 🧀 Data Versioning with DVC

> Based on the AC215 (Harvard) Lecture 11 data versioning tutorial ([dlops-io/data-versioning](https://github.com/dlops-io/data-versioning)). Added here: [changes so it runs in your own GCP project and from Windows](#changes-in-this-version), [running notes](#running-notes) and [findings](#findings). This repo is the tutorial's own result: its tags `dataset_v20` (15 pictures) and `dataset_v21` (21 pictures) are the two dataset versions. The lecture's first tutorial, data labeling with Label Studio, is in [cheese-data-labeling](https://github.com/VinayakMokashi/cheese-data-labeling).

A hands-on tutorial for versioning the Cheese App image dataset with **DVC**, **Git**, **Docker**, and **Google Cloud Storage (GCS)**.

You’ll use Docker to run DVC in a consistent development environment, store the actual image files in GCS, and use Git tags to identify specific versions of the dataset.

## What you’ll build

The goal: **create reproducible versions of a dataset.**

You will do this in two rounds:

1. 🛠️ **Set up your own repository and cloud storage.** Create a writable copy of the class repository, create a GCP service account, and prepare a GCS bucket.

2. 🐳 **Start a DVC development container.** Use Docker to run the tools and mount your GCS image folder inside the container.

3. 📦 **Create the first dataset version.** Track the original Cheese App dataset with DVC, push it to GCS, and tag it in Git as `dataset_v20`.

4. 🔄 **Update the dataset and create a new version.** Add images, update DVC tracking, and tag the new state as `dataset_v21`.

By the end, you will be able to retrieve a specific version of the dataset instead of relying on whichever files happen to be in the bucket today.

## Prerequisites

Complete the following before starting:

- Install and start the latest version of Docker Desktop.
- Have a GCP account and project.
- Have access to a GCS bucket.
- Have Git and a GitHub account.
- Configure GitHub SSH access if you use the SSH commands below.

> You need a GCP service-account key for this tutorial. Keep it private and never commit it to GitHub.

---

## Contents

Four walkthroughs:

- [Prepare Docker and create your repository](#-prepare-docker-and-create-your-repository)
- [Set up GCP storage and credentials](#-set-up-gcp-storage-and-credentials)
- [Start the DVC container](#-start-the-dvc-container)
- [Create and view dataset versions](#-create-and-view-dataset-versions)

---

# 🛠️ Prepare Docker and Create Your Repository

**Step 1 of 4 — prepare a clean local development environment.** First, make sure Docker is ready. Then create your own GitHub repository, since the class repository only gives you read access.

## Make sure we do not have any running containers and clear up unused images

- Run:

  ```bash
  docker container ls
  ```

- Stop any container that is running.

- Run:

  ```bash
  docker system prune
  ```

- Run:

  ```bash
  docker image ls
  ```

> 💡 **Tip:** `docker system prune` removes unused Docker resources. Read the confirmation prompt before entering `y`.

## Clone the class repository

Clone the `data-versioning-ac215` branch:

```bash
git clone -b main git@github.com:dlops-io/data-versioning.git
```

> 💡 **Tip:** This command uses SSH. You need to add your public SSH key to GitHub first. Alternatively, you can clone with HTTPS.

### Clone the repository using HTTPS

Run this in your terminal:

```bash
git clone -b main https://github.com/dlops-io/data-versioning.git
```

Then enter the folder:

```bash
cd data-versioning
```

This uses **HTTPS instead of SSH**, so you don’t need an SSH key.

Move into the project folder:

```bash
cd data-versioning
```

Remove the existing Git metadata:

```bash
rm -rf .git
```

Initialize a new Git repository:

```bash
git init
```

> ⚠️ **Why remove `.git`?** The cloned repository is connected to the original class repository. Removing `.git` disconnects it so you can connect the code to a repository that you own.

## Create your own private GitHub repository

Create a new **private** repository on GitHub called `data-versioning`.

Do not add a README, license, or `.gitignore` when creating it because these files already exist locally.

Your repository URL should look like this:

```text
git@github.com:YOUR_GITHUB_USERNAME/data-versioning.git
```
Or, if you are using HTTPS, use this instead:

```bash
git remote set-url origin https://github.com/raima2001/data-versioning.git
```
in the next incoming steps.

Connect your local project to the new repository and push it:

```bash
git branch -M main
git remote add origin git@github.com:YOUR_GITHUB_USERNAME/data-versioning.git
git add .
git commit -m "Initial commit"
git push -u origin main
```

---

# ☁️ Set Up GCP Storage and Credentials

**Step 2 of 4 — give the container secure access to cloud storage.** You will create a service account and prepare two folders in your GCS bucket: one for dataset images and one for DVC’s versioned files.

## Add the `secrets` folder

Create a folder named `secrets` next to your `data-versioning` folder.

Your folder structure should look like this:

```text
parent-folder/
├── data-versioning/
└── secrets/
```

> 🔒 **Important:** Keeping `secrets` outside the repository helps prevent you from accidentally uploading credentials to GitHub.

## Set up a GCP service account

3. Create a new service account in the GCP console named:

   ```text
   data-service-account
   ```

4. For **Service account permissions**, choose:

   ```text
   Cloud Storage → Storage Admin
   ```

5. Click **Continue**, then **Done**.
6. In the service-account list, click the three dots (`⋮`) in the **Actions** column and select **Manage keys**.
7. Select **Add Key → Create new key → JSON**.
8. Download the JSON key file.
9. Copy it into your `secrets` folder and rename it:

   ```text
   data-service-account.json
   ```

> ⚠️ **Never commit this JSON file to GitHub.** It is a private credential that grants access to your GCP resources.

## Create folders in your GCS bucket

Go to the [GCS browser](https://console.cloud.google.com/storage/browser).

Inside your bucket, create these folders:

```text
YOUR_BUCKET_NAME/
├── dvc_store/
└── images/
```

- `images/` stores the Cheese App image dataset.
- `dvc_store/` stores the DVC-managed copies of each dataset version.

---

# 🐳 Start the DVC Container

**Step 3 of 4 — run DVC in a consistent Docker environment.** The container mounts the images in your GCS bucket into the project, so DVC can track them.

## Configure the container parameters

Inside your local `data-versioning` folder, open `docker-shell.sh`.

Replace the following values with your own setup:

```bash
export GCS_BUCKET_NAME="YOUR_BUCKET_NAME"
export GCP_PROJECT="YOUR_GCP_PROJECT_ID"
export GCP_ZONE="YOUR_GCP_ZONE"
```

For example:

```bash
export GCS_BUCKET_NAME="cheese-app-data-versioning"
export GCP_PROJECT="ac215-project"
export GCP_ZONE="us-central1-a"
```

## 🧩 About `docker-entrypoint.sh`

The project includes a file named `docker-entrypoint.sh`.

An entrypoint script automatically runs when the container starts. It performs setup tasks that must happen every time the container runs.

For this container, it:

- Mounts your GCS bucket inside the container.
- Connects the bucket’s `images` folder to:

  ```text
  /app/cheese_dataset
  ```

This makes the images stored in GCS available inside the container as the local `cheese_dataset` folder.

Before we start the docker container, make sure to upload some pictures in the `images` folder in your GCS Bucket folder in order to see the changes in your dataset versions

## Run `docker-shell.sh`

Make sure you are inside the `data-versioning` folder:

```bash
cd data-versioning
```

Start the DVC development container:

```bash
sh docker-shell.sh
```

> 💡 **Note:** Run the DVC commands in the next section inside this container unless the tutorial says otherwise.

---

# 📦 Create and View Dataset Versions

**Step 4 of 4 — use DVC and Git together to create reproducible dataset versions.**

DVC and Git have different jobs:

| Tool | What it tracks |
|---|---|
| Git | Code and small DVC metadata files |
| DVC | Large dataset files |
| GCS | The remote location where DVC stores dataset versions |

## Create the first dataset version

### Initialize DVC

Inside the container, run:

```bash
dvc init
```

This creates the DVC configuration files in your project.

### Add the GCS remote registry

Connect DVC to the `dvc_store` folder in your bucket:

```bash
dvc remote add -d cheese_dataset gs://YOUR_BUCKET_NAME/dvc_store
```

For example:

```bash
dvc remote add -d cheese_dataset gs://cheese-app-data-versioning/dvc_store
```

### Add the dataset to DVC

Tell DVC to track the dataset:

```bash
dvc add cheese_dataset
```

DVC creates a small `.dvc` metadata file describing the exact state of the dataset.

### Push the dataset to GCS

Upload the DVC-tracked dataset files:

```bash
dvc push
```

You can now open your GCS bucket and inspect the `dvc_store` folder.

> 💡 **Tip:** The actual image files are stored in GCS. Git does not need to store these large files directly.

### Update Git to track the DVC metadata

Run these commands **outside the container**, from your local `data-versioning` folder:

```bash
git status
git add .
git commit -m "Track initial cheese dataset with DVC"
git tag -a dataset_v20 -m "First version of cheese dataset"
git push --atomic origin main dataset_v20
```
> ‼️ **Disclaimer** The name-tag of the dataset might not be 'dataset_v20' for you as this tag is taken. Try with different numbers and see which might work for you for e.g. dataset_v21, dataset_v22, dataset_v23, etc. 
> 💡 **Why tag the commit?** The Git tag `dataset_v20` gives this exact dataset state a memorable name. Later, you can return to that version instead of guessing which data was used.

## View `dataset_v20` in Colab

- Open the [Colab Notebook](https://colab.research.google.com/drive/18KYngbvVQGYu_1LK61M7xh6XI1_KskXL?usp=sharing).
- Follow the instructions in the notebook.
- View the dataset associated with `dataset_v20`.

---

# 🔄 Create an Updated Dataset Version: `dataset_v21`

Now, simulate a real-world dataset update by adding new images.

## Upload images

Upload a few additional images to the `images` folder in your GCS bucket:

```text
YOUR_BUCKET_NAME/images/
```

Because this folder is mounted into the container as `/app/cheese_dataset`, the new files will appear in the dataset directory.

## Add the changed dataset to DVC

Inside the container, run:

```bash
dvc add cheese_dataset
```

Push the updated dataset to GCS:

```bash
dvc push
```

## Update Git and create `dataset_v21`

Run these commands **outside the container**:

```bash
git status
git add .
git commit -m "Add images to cheese dataset"
git tag -a dataset_v21 -m "Updated cheese dataset with additional images"
git push --atomic origin main dataset_v21
```
> ‼️ **Disclaimer** Again, he name-tag of the dataset might not be 'dataset_v21' for you as this tag is taken. Try with different numbers and see which might work for you for e.g. dataset_v22, dataset_v23, dataset_v24, etc. 
> ⚠️ **Note:** You only need to run `git remote add origin ...` once, when you first create your repository. Do not add it again here.

You now have two dataset versions:

| Git Tag | Dataset State |
|---|---|
| `dataset_v20` | Original Cheese App image dataset |
| `dataset_v21` | Dataset with additional uploaded images |

## View `dataset_v21` in Colab

- Open the [Colab Notebook](https://colab.research.google.com/drive/18KYngbvVQGYu_1LK61M7xh6XI1_KskXL?usp=sharing).
- Follow the instructions in the notebook.
- View the dataset associated with `dataset_v21`.

---

# 🎉 What You Learned

You used Git and DVC together to version a dataset:

- DVC tracked the dataset contents.
- GCS stored the large image files.
- Git stored the lightweight DVC metadata.
- Git tags identified meaningful dataset versions.
- Colab let you retrieve and inspect a specific version.

This workflow makes ML experiments reproducible because you can always identify exactly which dataset version was used.

---

# 🧹 Docker Cleanup

When you are done, clean up Docker resources:

- Run:

  ```bash
  docker container ls
  ```

- Stop any container that is running.

- Run:

  ```bash
  docker system prune
  ```

- Run:

  ```bash
  docker image ls
  ```

---

# Changes in this version

- `docker-shell.sh` (the README's Step 3 edit, picked up by the first version's `git add .`), marked `# CHANGED`: my bucket
  and project (`harvard-mlops-cheese-versioning`, `harvard-mlops`) instead of the course's; `MSYS_NO_PATHCONV=1` so
  Git Bash on Windows doesn't rewrite the container paths; `-ti` only when there is a terminal, so commands can be
  piped in.
- `.dvc/config` and `cheese_dataset.dvc` are the tutorial's own output: `dvc init -f` and
  `dvc remote add -d cheese_dataset gs://harvard-mlops-cheese-versioning/dvc_store` (the course repo's config pointed
  at the course's bucket, [finding 2](#findings)), then the dataset pointer of each version.
- History: the README's procedure (clone, new Git repo, "Initial commit"), then the tutorial's two commits with the tags
  `dataset_v20` and `dataset_v21`. This notes commit comes after them, so the tags still point at the two versions.
- New `scripts/`, run from the repo folder:
  - `setup_gcp_storage.sh`: Step 2 with gcloud: checks the service account and key, creates the bucket and its
    `dvc_store/` and `images/` folders (made the way the console makes them).
  - `upload_images.sh v20` / `v21`: uploads 15, then 6 more, of the data-labeling tutorial's pictures to `images/`.
  - `start_dvc_container.sh`: Step 3, `sh docker-shell.sh` with read-only checks piped in.
  - `first_version_dvc.sh`: the first version's commands inside the container: `dvc init -f`, `dvc remote add`, a
    guard that stops unless the remote is my bucket, `dvc add`, `dvc push`.
  - `second_version_dvc.sh`: `dvc add`, `dvc diff dataset_v20`, the same guard, `dvc push`.
  - `commit_version.sh`: the Git part outside the container: `git reset` + `git add .` ([finding 5](#findings)), a
    scan of the staged changes for keys and emails, commit, annotated tag.
- New `notebook/L05_data1_versioning_local.ipynb`: the lecture's Colab notebook run locally, saved with the outputs of
  a full run. Six cells are marked `# CHANGED`: a venv instead of `pip install`, the service-account key instead of
  Colab's sign-in, Git Credential Manager instead of a personal access token ([finding 6](#findings)), this repo
  instead of a TA's, and `shutil.rmtree` instead of `rm -rf`.
- New `logs/`: the run's logs 01 and 10–15, with local paths masked and Docker build progress left out.
- New `.gitattributes` (shell scripts keep LF line endings in a Windows clone, [finding 9](#findings)) and a
  `.gitignore` line for the notebook's downloads.
- README: removed a stray line at the very end (the title repeated after the last code fence).

To rerun from a clone of this repo with your own project, bucket and repo:

- Change the project and bucket in `docker-shell.sh`, `scripts/setup_gcp_storage.sh` (`P=`, `B=`) and
  `scripts/upload_images.sh` (`B=`), and the bucket name in the guards of `scripts/first_version_dvc.sh` and
  `scripts/second_version_dvc.sh`. Change the repo URL in the notebook's cells 13, 15 and 19 to yours.
- This repo already has the tags `dataset_v20` and `dataset_v21`: start from the course repo as its README says, or use
  other tag names. The Git step is `bash scripts/commit_version.sh "<commit message>" <tag> "<tag message>"`.
- The notebook's venv and kernel (Windows paths; `bin/python` elsewhere), next to the repo:
  `uv venv --seed ../.venv-dvc`, then `uv pip install --python ../.venv-dvc/Scripts/python.exe dvc==3.63.0
  dvc-gs==3.0.2 pathspec==0.12.1 opencv-python-headless numpy pandas google-cloud-storage ipykernel nbconvert`, then
  `../.venv-dvc/Scripts/python.exe -m ipykernel install --prefix ../.venv-dvc --name lec11-dvc`. Open the notebook with
  the `lec11-dvc` kernel; it expects the key in `../secrets/` next to the repo.

# Running notes

Run on 2027-01-01 on Windows 11 with Docker Engine 29.8.1 (Docker Desktop 4.93.0, WSL 2) and Git Bash, in GCP project
`harvard-mlops`.

- **Prepare Docker and create the repository:** `docker system prune` skipped ([finding 4](#findings)); the repo was
  made with the README's procedure as a private repo (log 01), and renamed and made public when published.
- **Set up GCP storage and credentials:** the service account `data-service-account` and its key from the data-labeling
  tutorial were reused (same name, role and file). New bucket `harvard-mlops-cheese-versioning` with `dvc_store/` and
  `images/` as zero-byte folder objects (log 10).
- **Start the DVC container:** 15 of the 21 pictures uploaded to `images/`. The first build took about 5 minutes
  (image 2.71 GB: Python 3.11.18, dvc 3.63.0, gcsfuse 4.2.2); inside, `cheese_dataset/` listed the 15 pictures
  (log 11).
- **First version:** `dvc init` refused ([finding 3](#findings)); `dvc init -f`, then the remote set to my bucket and
  checked. `dvc add` recorded 15 files, 3,210,222 bytes; `dvc push` uploaded 16 files (the 15 pictures and the
  folder's listing). Commit `4a4b9b0` and tag `dataset_v20` (log 12).
- **View `dataset_v20`:** the notebook run locally needed the two fixes in [finding 6](#findings), and the
  service-account key in place of Colab's sign-in (without it the private bucket refused an anonymous reader). It
  printed "Number of items: 15", and the downloaded files were byte-identical to the uploaded ones (log 13).
- **`dataset_v21`:** 6 more pictures; `dvc diff dataset_v20` listed exactly those 6 as added; `dvc push` uploaded
  7 files. Commit `e867446` and tag `dataset_v21` (log 14).
- **View `dataset_v21`:** the full notebook fetched both tags: `dataset_v20` gave 15 items and `dataset_v21` gave 21,
  all byte-identical to the originals (log 15, and the saved notebook).
- Before each push the repo was checked: private, no other collaborators, watchers, webhooks or CI.
- The pictures were in this run's private bucket, which is deleted once the run is published; the saved notebook and
  the logs show the results. To rerun, see the end of [Changes in this version](#changes-in-this-version).

# Findings

1. **The README's clone section has three slips.** It says to clone the `data-versioning-ac215` branch, but the
   command clones `main`. `cd data-versioning` appears twice in a row, and the second one fails. The HTTPS option
   runs `git remote set-url origin https://github.com/raima2001/data-versioning.git`: a TA's account, and right after
   `git init` there is no `origin` to set. `git remote add origin https://github.com/<you>/data-versioning.git` works.
2. **The course repo points at the course's project and bucket:** `ac215-project` and `cheese-app-data-versioning` in
   `docker-shell.sh`, and the DVC remote in `.dvc/config`, so a `dvc push` from the course repo as it stands would try
   the course's bucket. Changed here to mine.
3. **`dvc init` refuses on the repo as cloned.** It already ships a DVC setup (the course's remote and a 5-file
   `cheese_dataset.dvc`), so "Initialize DVC" fails with "'.dvc' exists. Use `-f` to force". `dvc init -f` starts
   over, and then the README's `dvc remote add -d` works as written.
4. **`docker system prune`** (Step 1 and Docker Cleanup) removes every stopped container, unused network and the build
   cache on the machine, other projects' included.
5. **On Windows, `dvc init` inside the container stages `.dvcignore` as executable** (files on the bind mount look
   755 in Linux), so the README's `git add .` commits a mode change. `git reset` before `git add .` avoids it.
6. **The notebook outside Colab (Windows):** DVC's Git library (dulwich) reads only `~/.gitconfig`, not Git for
   Windows' system config where Git Credential Manager is set, so cloning the private repo failed with "No valid
   credentials provided". `GIT_CONFIG_SYSTEM="C:/Program Files/Git/etc/gitconfig"` fixes it without a token. And
   dvc 3.63.0 fails with pathspec 1.x (`cannot import name '_DIR_MARK'`); the repo's `uv.lock` pins 0.12.1.
7. **DVC sends anonymous usage reports by default**; `DVC_NO_ANALYTICS=1` turns them off without changing repo files.
8. **The Dockerfile isn't pinned:** gcsfuse, google-cloud-cli and uv install at their latest versions, so a later build
   can differ from this run's, and it uses `apt-key`, which is deprecated (a warning on Debian 12, removed in 13).
9. **Without `.gitattributes`, a Windows clone gets CRLF line endings** in the shell scripts, and
   `docker-entrypoint.sh` then fails inside the container.
10. **gcsfuse runs without implicit folders**, so `images/` must exist as a folder object in the bucket; the README's
    "Create folders in your GCS bucket" step matters.
