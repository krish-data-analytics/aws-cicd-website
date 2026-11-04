# Automated Deployment of a Website on AWS Cloud using a CI/CD Pipeline

BCA Summer Training Project: Krish Bhatia, BCA 5th Semester,
Trinity Institute of Professional Studies, Dwarka.

Push code to GitHub and it goes live on AWS automatically.

## How it works

```
Developer --git push--> GitHub --> GitHub Actions --> Amazon S3 --> Amazon CloudFront --> User's browser
                                   (Build > Test > Deploy)  (storage)    (fast delivery, HTTPS)
```

| Stage | What happens | Where |
| --- | --- | --- |
| 1. Commit | You push code to the `main` branch | Git / GitHub |
| 2. Build | Site files are copied into `dist/` | `build` job |
| 3. Test | `scripts/test_site.py` checks the HTML; failure stops the pipeline | `test` job |
| 4. Deploy | Files are synced to S3, CloudFront cache is cleared | `deploy` job |

## Folder structure

```
index.html                     The website
scripts/test_site.py           Automated tests (Test stage)
scripts/aws_setup_cloudshell.sh  One-time AWS setup, run in AWS CloudShell
.github/workflows/deploy.yml   The CI/CD pipeline (YAML)
docs/SETUP_GUIDE.md            Step-by-step AWS + GitHub setup
```

## Run the tests on your own computer

```
python scripts/test_site.py
```

## Set it up

Follow `docs/SETUP_GUIDE.md`. You need a free AWS account and a GitHub account.
