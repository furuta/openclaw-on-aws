🌐 Languages: English | [日本語](README_ja.md)

# OpenClaw on AWS

Deploy EC2 environment for OpenClaw using CloudFormation. OpenClaw is installed manually after SSH access.

## Prerequisites

1. **AWS CLI** installed and configured

   ```bash
   aws configure
   ```

2. **EC2 Key Pair** created
   ```bash
   # Create a key pair if you don't have one
   aws ec2 create-key-pair \
     --key-name openclaw-key \
     --region us-east-1 \
     --query 'KeyMaterial' \
     --output text > ~/.ssh/openclaw-key.pem
   chmod 400 ~/.ssh/openclaw-key.pem
   ```

## Deploy

```bash
./deploy.sh <KeyPairName>

# Example
./deploy.sh openclaw-key
```

Deployment takes approximately 5-10 minutes.

## Connect

### Connect via SSH

```bash
ssh -i ~/.ssh/openclaw-key.pem ubuntu@<PublicIP>
```

### Connect via SSM Session Manager

```bash
aws ssm start-session --target <InstanceId> --region us-east-1
```

## Install OpenClaw

After connecting via SSH, install OpenClaw following the official instructions:

```bash
# Install OpenClaw
curl -fsSL https://openclaw.ai/install.sh | bash

# Initialize OpenClaw
openclaw onboard
```

See [https://openclaw.ai/](https://openclaw.ai/) for detailed installation instructions.

## Structure

```
openclaw/
├── cloudformation/
│   └── openclaw-stack.yaml    # CloudFormation template
├── deploy.sh                  # Deploy script
└── README.md
```

### Resources Created

- VPC (10.0.0.0/16)
- Public Subnet
- Internet Gateway
- Security Group (SSH + SSM)
- VPC Endpoints (SSM x 3)
- EC2 Instance (t3.medium, Ubuntu 22.04)
- Elastic IP
- IAM Role (SSM)

### Pre-installed

- Node.js 22
- Git
- curl, unzip

## Delete

```bash
aws cloudformation delete-stack --stack-name openclaw-stack --region us-east-1
```

## Pricing

- **EC2**: t3.medium ≈ $0.0416/hour (us-east-1)
- **Elastic IP**: Free while in use, $0.005/hour when stopped
- **VPC Endpoints**: $0.01/hour each

## Browser Access

To access OpenClaw running on EC2 from your local browser, use SSH port forwarding:

```bash
ssh -L 18789:127.0.0.1:18789 -i ~/.ssh/openclaw-key.pem ubuntu@<PublicIP>
```

After the connection is established, open [http://localhost:18789](http://localhost:18789) in your browser.

## Troubleshooting

### Cannot connect via SSH

- Check if SSH (22) is allowed in Security Group
- Verify your source IP is permitted

### Node.js not found

```bash
# Check installation logs
sudo cat /var/log/user-data.log
```

### `openclaw: command not found`

Add OpenClaw to your PATH:

```bash
export PATH="/home/ubuntu/.npm-global/bin:$PATH"
hash -r
```

### TUI rejected with `gateway connect failed: Error: pairing required`

Your device may be pending approval. Check and approve it:

```bash
openclaw devices list
openclaw devices approve <DeviceID>
```
