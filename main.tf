terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.70"
    }
  }
  required_version = ">= 1.5.0"
  backend "s3" {
    bucket         = "sc-490909520477-pp-5u3dxotim6ud2-s3bucket-9kqsyxky76d4"
    key            = "service-catalog.tfstate"
    region         = "ap-south-1"
    encrypt        = true
  }
}

# terraform {
#   required_version = ">= 1.5.0"

#   cloud {
#     organization = "servicecatalog"
#     workspaces {
#       name = "490909520477-pp-7mpfvp4vv4dw2"
#     }
#   }

#   required_providers {
#     aws = {
#       source  = "hashicorp/aws"
#       version = "~> 5.70"
#     }
#   }
# }

provider "aws" {
  region = var.region
}

data "aws_caller_identity" "current" {}
data "aws_organizations_organization" "main" {}

# Enable organization access for portfolio sharing
resource "aws_servicecatalog_organizations_access" "org_access" {
  enabled = true
}

# Artifacts S3 Bucket for .tar.gz files
resource "aws_s3_bucket" "artifacts" {
  bucket = "sc-artifacts-${data.aws_caller_identity.current.account_id}-${var.region}"
}

resource "aws_s3_bucket_public_access_block" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id
  versioning_configuration { status = "Enabled" }
}

# Core Portfolio
resource "aws_servicecatalog_portfolio" "core" {
  name          = "Core Services Portfolio"
  description   = "EC2, S3, RDS managed via TF"
  provider_name = "YourOrg"
  tags = { ManagedBy = "Terraform" }
}

# Share portfolio with organization
resource "aws_servicecatalog_portfolio_share" "org_share" {
  portfolio_id = aws_servicecatalog_portfolio.core.id
  principal_id = "arn:aws:organizations::${data.aws_caller_identity.current.account_id}:organization/${data.aws_organizations_organization.main.id}"
  type         = "ORGANIZATION"
  depends_on   = [aws_servicecatalog_organizations_access.org_access]
}

# Upload .tar.gz files (ensure these files exist in templates/ directory)
resource "aws_s3_object" "ec2_tar" {
  bucket = aws_s3_bucket.artifacts.id
  key    = "ec2-product-v1.tar.gz"
  source = "${path.module}/templates/ec2/ec2-product-v1.tar.gz"
  etag   = filemd5("${path.module}/templates/ec2/ec2-product-v1.tar.gz")
}

resource "aws_s3_object" "s3_tar" {
  bucket = aws_s3_bucket.artifacts.id
  key    = "s3-product-v1.tar.gz"
  source = "${path.module}/templates/s3/s3-product-v1.tar.gz"
  etag   = filemd5("${path.module}/templates/s3/s3-product-v1.tar.gz")
}

# Uncomment for RDS
# resource "aws_s3_object" "rds_tar" {
#   bucket = aws_s3_bucket.artifacts.id
#   key    = "rds-product-v1.tar.gz"
#   source = "${path.module}/templates/rds/rds-product-v1.tar.gz"
#   etag   = filemd5("${path.module}/templates/rds/rds-product-v1.tar.gz")
# }

# IAM Role for Launch Constraints (shared across products)
resource "aws_iam_role" "launch_role" {
  name = "ServiceCatalogLaunchRole"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "servicecatalog.amazonaws.com"
        }
      }
    ]
  })
  tags = { ManagedBy = "Terraform" }
}

# IAM Policies for Launch Role
resource "aws_iam_role_policy_attachment" "ec2_launch_policy" {
  role       = aws_iam_role.launch_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2FullAccess"
}

resource "aws_iam_role_policy_attachment" "s3_launch_policy" {
  role       = aws_iam_role.launch_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonS3FullAccess"
}


resource "aws_iam_role_policy_attachment" "rds_launch_policy" {
  role       = aws_iam_role.launch_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonRDSFullAccess"
}

resource "aws_iam_policy" "STSlaunchpolicy" {
  name        = "STSlaunchpolicy"
  description = "STSLaunchpolicy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "sts:AssumeRole"
        Resource = "arn:aws:iam::490909520477:role/ServiceCatalogLaunchRole"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "parser_assume_launch_role" {
  role       = "ServiceCatalogTerraformCloudParameterParser"
  policy_arn = aws_iam_policy.STSlaunchpolicy.arn
}

resource "aws_iam_role_policy_attachment" "lambda_full_access" {
  role       = "ServiceCatalogTerraformCloudParameterParser"
  policy_arn = "arn:aws:iam::aws:policy/AWSLambda_FullAccess"
}

resource "aws_iam_role_policy_attachment" "lambda_basic_execution" {
  role       = "ServiceCatalogTerraformCloudParameterParser"
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy_attachment" "servicecatalog_admin_full" {
  role       = "ServiceCatalogTerraformCloudParameterParser"
  policy_arn = "arn:aws:iam::aws:policy/AWSServiceCatalogAdminFullAccess"
}

resource "aws_iam_role_policy_attachment" "servicecatalog_enduser_full" {
  role       = "ServiceCatalogTerraformCloudParameterParser"
  policy_arn = "arn:aws:iam::aws:policy/AWSServiceCatalogEndUserFullAccess"
}

resource "aws_iam_role_policy_attachment" "xray_write_only" {
  role       = "ServiceCatalogTerraformCloudParameterParser"
  policy_arn = "arn:aws:iam::aws:policy/AWSXrayWriteOnlyAccess"
}


resource "aws_iam_policy" "servicecatalog_policy" {
  name        = "ServiceCatalogPolicy"
  description = "IAM policy for AWS Service Catalog with required permissions"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = [
          "servicecatalog:*",
          "resource-groups:*",
          "tag:GetResources",
          "tag:GetTagKeys",
          "tag:GetTagValues",
          "cloudformation:Describe*",
          "cloudformation:List*",
          "ec2:Describe*",
          "s3:List*",
          "iam:GetRole",
          "iam:List*",
          "logs:Describe*",
          "cloudwatch:Describe*",
          "tag:TagResources"
        ]
        Resource = "*"
      }
    ]
  })
}



resource "aws_iam_role_policy_attachment" "attach_servicecatalog_policy" {
  role       = aws_iam_role.servicecatalog_role.name
  policy_arn = aws_iam_policy.servicecatalog_policy.arn
}

resource "aws_iam_role" "servicecatalog_role" {
  name = "ServiceCatalogLaunchRole"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "servicecatalog.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      },
      {
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::490909520477:role/ServiceCatalogTerraformCloudParameterParser"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}


# Uncomment for RDS
# resource "aws_iam_role_policy_attachment" "rds_launch_policy" {
#   role       = aws_iam_role.launch_role.name
#   policy_arn = "arn:aws:iam::aws:policy/AmazonRDSFullAccess"
# }

# EC2 Product (EXTERNAL type for .tar.gz)
resource "aws_servicecatalog_product" "ec2" {
  name  = "EC2 Instance"
  owner = "YourOrg"
  type  = "TERRAFORM_CLOUD"

  provisioning_artifact_parameters {
    name                     = "v1.0"
    description              = "EC2 with params via Terraform"
    type                     = "TERRAFORM_CLOUD"
    disable_template_validation = true
    template_url             = "https://${aws_s3_bucket.artifacts.bucket_regional_domain_name}/${aws_s3_object.ec2_tar.key}"
  }

  tags = { ManagedBy = "Terraform" }
}

# Associate EC2 Product with Portfolio
resource "aws_servicecatalog_product_portfolio_association" "ec2_assoc" {
  product_id   = aws_servicecatalog_product.ec2.id
  portfolio_id = aws_servicecatalog_portfolio.core.id
}


# Launch Constraint for EC2
resource "aws_servicecatalog_constraint" "ec2_constraint" {
  product_id      = aws_servicecatalog_product.ec2.id
  portfolio_id    = aws_servicecatalog_portfolio.core.id
  type            = "LAUNCH"
  parameters      = jsonencode({
    "RoleArn" = aws_iam_role.launch_role.arn
  })
  description     = "Launch constraint for EC2 product"
  depends_on      = [aws_servicecatalog_product_portfolio_association.ec2_assoc]
}

# S3 Product (EXTERNAL type for .tar.gz)
resource "aws_servicecatalog_product" "s3" {
  name  = "S3 Bucket"
  owner = "YourOrg"
  type  = "TERRAFORM_CLOUD"

  provisioning_artifact_parameters {
    name                     = "v1.0"
    description              = "S3 with params via Terraform"
    type                     = "TERRAFORM_CLOUD"
    disable_template_validation = true
    template_url             = "https://${aws_s3_bucket.artifacts.bucket_regional_domain_name}/${aws_s3_object.s3_tar.key}"
  }

  tags = { ManagedBy = "Terraform" }
}

# Associate S3 Product with Portfolio
resource "aws_servicecatalog_product_portfolio_association" "s3_assoc" {
  product_id   = aws_servicecatalog_product.s3.id
  portfolio_id = aws_servicecatalog_portfolio.core.id
}

# Launch Constraint for S3
resource "aws_servicecatalog_constraint" "s3_constraint" {
  product_id      = aws_servicecatalog_product.s3.id
  portfolio_id    = aws_servicecatalog_portfolio.core.id
  type            = "LAUNCH"
  parameters      = jsonencode({
    "RoleArn" = aws_iam_role.launch_role.arn
  })
  description     = "Launch constraint for S3 product"
  depends_on      = [aws_servicecatalog_product_portfolio_association.s3_assoc]
}

#RDS
resource "aws_s3_object" "rds_tar" {
  bucket = aws_s3_bucket.artifacts.id
  key    = "rds-products-v1.tar.gz"
  source = "${path.module}/templates/rds/rds-products-v1.tar.gz"
  etag   = filemd5("${path.module}/templates/rds/rds-products-v1.tar.gz")
}
# resource "aws_iam_role_policy_attachment" "rds_launch_policy" {
#   role       = aws_iam_role.launch_role.name
#   policy_arn = "arn:aws:iam::aws:policy/AmazonRDSFullAccess"
# }
resource "aws_servicecatalog_product" "rds" {
  name  = "RDS DB"
  owner = "YourOrg"
  type  = "TERRAFORM_CLOUD"

  provisioning_artifact_parameters {
    name                        = "v1.0"
    description                 = "RDS with params via Terraform"
    type                        = "TERRAFORM_CLOUD"
    disable_template_validation = true
    template_url                = "https://${aws_s3_bucket.artifacts.bucket_regional_domain_name}/${aws_s3_object.rds_tar.key}"
  }

  tags = { ManagedBy = "Terraform" }
}
resource "aws_servicecatalog_product_portfolio_association" "rds_assoc" {
  product_id   = aws_servicecatalog_product.rds.id
  portfolio_id = aws_servicecatalog_portfolio.core.id
}
resource "aws_servicecatalog_constraint" "rds_constraint" {
  product_id   = aws_servicecatalog_product.rds.id
  portfolio_id = aws_servicecatalog_portfolio.core.id
  type         = "LAUNCH"
  parameters   = jsonencode({
    "RoleArn" = aws_iam_role.launch_role.arn
  })
  description  = "Launch constraint for RDS product"

  depends_on = [aws_servicecatalog_product_portfolio_association.rds_assoc]
}


# Uncomment for RDS Product
# resource "aws_servicecatalog_product" "rds" {
#   name  = "RDS DB"
#   owner = "YourOrg"
#   type  = "EXTERNAL"
#
#   provisioning_artifact_parameters {
#     name                     = "v1.0"
#     description              = "RDS with params via Terraform"
#     type                     = "EXTERNAL"
#     disable_template_validation = true
#     template_url             = "https://${aws_s3_bucket.artifacts.bucket_regional_domain_name}/${aws_s3_object.rds_tar.key}"
#   }
#
#   tags = { ManagedBy = "Terraform" }
# }
#
# resource "aws_servicecatalog_product_portfolio_association" "rds_assoc" {
#   product_id   = aws_servicecatalog_product.rds.id
#   portfolio_id = aws_servicecatalog_portfolio.core.id
# }
#
# resource "aws_servicecatalog_constraint" "rds_constraint" {
#   product_id      = aws_servicecatalog_product.rds.id
#   portfolio_id    = aws_servicecatalog_portfolio.core.id
#   type            = "LAUNCH"
#   parameters      = jsonencode({
#     "RoleArn" = aws_iam_role.launch_role.arn
#   })
#   description     = "Launch constraint for RDS product"
#   depends_on      = [aws_servicecatalog_product_portfolio_association.rds_assoc]
# }



# resource "aws_lambda_permission" "allow_service_catalog" {
#   statement_id  = "AllowServiceCatalogInvoke"
#   action        = "lambda:InvokeFunction"
#   function_name = "ServiceCatalogTerraformCloudParameterParser"
#   principal     = "servicecatalog.amazonaws.com"
#   source_account = "490909520477"
# }