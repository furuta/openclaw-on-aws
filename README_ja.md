🌐 Languages: [English](README.md) | 日本語

# OpenClaw on AWS

CloudFormation を使用して OpenClaw 用の EC2 環境をデプロイします。OpenClaw は SSH 接続後に手動でインストールします。

## 前提条件

1. **AWS CLI** がインストール・設定済み

   ```bash
   aws configure
   ```

2. **EC2 キーペア** が作成済み
   ```bash
   # キーペアがない場合は作成
   aws ec2 create-key-pair \
     --key-name openclaw-key \
     --region us-east-1 \
     --query 'KeyMaterial' \
     --output text > ~/.ssh/openclaw-key.pem
   chmod 400 ~/.ssh/openclaw-key.pem
   ```

## デプロイ

```bash
./deploy.sh <KeyPairName>

# 例
./deploy.sh openclaw-key
```

デプロイ完了まで約 5-10 分かかります。

## 接続

### SSH で接続

```bash
ssh -i ~/.ssh/openclaw-key.pem ubuntu@<PublicIP>
```

### SSM Session Manager で接続

```bash
aws ssm start-session --target <InstanceId> --region us-east-1
```

## OpenClaw のインストール

SSH 接続後、公式の手順に従って OpenClaw をインストールします:

```bash
# OpenClaw をインストール
curl -fsSL https://openclaw.ai/install.sh | bash

# OpenClaw を初期化
openclaw onboard
```

詳細なインストール手順は [https://openclaw.ai/](https://openclaw.ai/) を参照してください。

## 構成

```
openclaw/
├── cloudformation/
│   └── openclaw-stack.yaml    # CloudFormation テンプレート
├── deploy.sh                  # デプロイスクリプト
└── README.md
```

### 作成されるリソース

- VPC (10.0.0.0/16)
- Public Subnet
- Internet Gateway
- Security Group (SSH + SSM)
- VPC Endpoints (SSM x 3)
- EC2 Instance (t3.medium, Ubuntu 22.04)
- Elastic IP
- IAM Role (SSM)

### プリインストール済み

- Node.js 22
- Git
- curl, unzip

## 削除

```bash
aws cloudformation delete-stack --stack-name openclaw-stack --region us-east-1
```

## 料金

- **EC2**: t3.medium ≈ $0.0416/時間 (us-east-1)
- **Elastic IP**: 使用中は無料、停止中は $0.005/時間
- **VPC Endpoints**: 各 $0.01/時間

## ブラウザからアクセス

ローカルのブラウザから EC2 上の OpenClaw にアクセスするには、SSH ポートフォワーディングを使用します:

```bash
ssh -L 18789:127.0.0.1:18789 -i ~/.ssh/openclaw-key.pem ubuntu@<PublicIP>
```

接続後、ブラウザで [http://localhost:18789](http://localhost:18789) を開きます。

## トラブルシューティング

### SSH 接続できない

- Security Group で SSH (22) が許可されているか確認
- 接続元 IP が許可されているか確認

### Node.js が見つからない

```bash
# インストールログを確認
sudo cat /var/log/user-data.log
```

### `openclaw: command not found`

PATH を通して解決:

```bash
export PATH="/home/ubuntu/.npm-global/bin:$PATH"
hash -r
```

### TUI で `gateway connect failed: Error: pairing required` と弾かれる

デバイスの承認が保留中の可能性があります。確認して承認します:

```bash
openclaw devices list
openclaw devices approve <DeviceID>
```
