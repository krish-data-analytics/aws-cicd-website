# Setup Guide (for beginners)

Do the parts in order. Total time: about 1 hour.

## Words you need to know

- **Cloud computing**: renting computers and storage from a company (here AWS) over the internet instead of buying your own.
- **AWS S3 (Simple Storage Service)**: online storage. A "bucket" is like a folder that holds your website files.
- **CloudFront**: AWS's delivery network (CDN). It keeps copies of your site close to visitors so it loads fast, and gives you an HTTPS link.
- **IAM**: AWS's system for users and permissions. We make a small user that can only upload to our bucket.
- **Git / GitHub**: Git saves versions of your code; GitHub stores them online.
- **CI/CD**: Continuous Integration (check code often) and Continuous Delivery (release it automatically).
- **GitHub Actions**: GitHub's built-in tool that runs the pipeline from the YAML file.

---

## Part 1: Create the S3 bucket

1. Sign in to the AWS Console and choose a region near you (for example **Asia Pacific (Mumbai) ap-south-1**).
2. Open **S3** and click **Create bucket**.
3. Bucket name: something unique, e.g. `krish-devops-site-2026`. Note it down.
4. Keep **Block all public access = ON**. CloudFront will reach the bucket privately.
5. Click **Create bucket**.

## Part 2: Create the CloudFront distribution

1. Open **CloudFront** and click **Create distribution**.
2. Origin domain: choose your S3 bucket.
3. Origin access: choose **Origin access control (OAC)** and click **Create new OAC** (keep defaults).
4. Viewer protocol policy: **Redirect HTTP to HTTPS**.
5. Default root object: `index.html`.
6. Create the distribution.
7. CloudFront shows a banner with a **bucket policy**. Click **Copy policy**, go to S3, open your bucket, **Permissions > Bucket policy**, paste it and save.
8. Note the **Distribution ID** (looks like `E1ABCDEF234567`) and the **Distribution domain name** (`dxxxx.cloudfront.net`). This domain is your live website address.

## Part 3: Create an IAM user for the pipeline

1. Open **IAM > Policies > Create policy > JSON** and paste the policy below. Replace `YOUR_BUCKET_NAME`, `YOUR_ACCOUNT_ID` and `YOUR_DISTRIBUTION_ID`.

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "UploadToBucket",
      "Effect": "Allow",
      "Action": ["s3:PutObject", "s3:DeleteObject", "s3:ListBucket"],
      "Resource": [
        "arn:aws:s3:::YOUR_BUCKET_NAME",
        "arn:aws:s3:::YOUR_BUCKET_NAME/*"
      ]
    },
    {
      "Sid": "ClearCache",
      "Effect": "Allow",
      "Action": "cloudfront:CreateInvalidation",
      "Resource": "arn:aws:cloudfront::YOUR_ACCOUNT_ID:distribution/YOUR_DISTRIBUTION_ID"
    }
  ]
}
```

2. Name it `github-deploy-policy`.
3. **IAM > Users > Create user** named `github-actions-deployer`, attach the policy above.
4. Open the user, **Security credentials > Create access key**, choose "Application running outside AWS", and copy the **Access key ID** and **Secret access key**. The secret is shown only once.

Never put these keys in your code, in a screenshot or in your report.

## Part 4: Put the code on GitHub

1. Create a new GitHub repository, e.g. `aws-cicd-website` (public or private).
2. In this project folder, run:

```
git init
git add .
git commit -m "Initial commit"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/aws-cicd-website.git
git push -u origin main
```

The first run of the pipeline will fail at Deploy because the secrets do not exist yet. That is expected.

## Part 5: Add the secrets

In the repository: **Settings > Secrets and variables > Actions > New repository secret**. Add these five:

| Name | Value |
| --- | --- |
| `AWS_ACCESS_KEY_ID` | Access key ID from Part 3 |
| `AWS_SECRET_ACCESS_KEY` | Secret access key from Part 3 |
| `AWS_REGION` | e.g. `ap-south-1` |
| `S3_BUCKET` | Your bucket name only (no `s3://`) |
| `CLOUDFRONT_DISTRIBUTION_ID` | Distribution ID from Part 2 |

## Part 6: Run and check

1. Open the **Actions** tab, click the latest run, then **Re-run all jobs** (or edit any text in `index.html` and push).
2. You should see three green ticks: build, test, deploy.
3. Open `https://dxxxx.cloudfront.net` (your distribution domain). Your site is live.
4. Change a sentence in `index.html`, commit and push. After 1 to 2 minutes the live site shows the change. That is the CI/CD pipeline working.

---

## Testing checklist (for your report)

| Type | What to check | Expected result |
| --- | --- | --- |
| Unit | Run `python scripts/test_site.py`; validate HTML at validator.w3.org | All 9 tests pass |
| Unit | Break the HTML on purpose (delete a closing tag) and push | Test job fails, Deploy is skipped, live site unchanged |
| Integration | Push a change and watch the Actions tab | GitHub, Actions and AWS work together; 3 green jobs |
| System | Change text, push, wait, open CloudFront URL | New text appears with no manual upload |
| System | Open the site on Chrome, Edge, and a phone | Layout fits every screen |
| System | Run Google Lighthouse in Chrome DevTools | Note Performance, Accessibility, SEO scores |
| Acceptance | Compare against the objectives in the synopsis | Each objective is met |

Take a screenshot of each result; they go straight into the Testing chapter.

## Common problems

| Problem | Fix |
| --- | --- |
| Deploy fails with "Credentials could not be loaded" | A secret name is misspelled or empty |
| `AccessDenied` on S3 sync | Bucket name in the IAM policy does not match the `S3_BUCKET` secret |
| Site shows `AccessDenied` XML | Bucket policy from CloudFront (Part 2, step 7) was not pasted |
| Old version still visible | Wait for the invalidation, then hard refresh (Ctrl+Shift+R) |
| CloudFront shows 403 at the root URL | Default root object is not set to `index.html` |

## Cost and safety

Stay within the AWS Free Tier and set a **Budget alert** (Billing > Budgets) at 1 USD. When the project is evaluated, you can delete the CloudFront distribution and empty and delete the bucket to avoid charges.
