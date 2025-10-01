output "portfolio_id" { value = aws_servicecatalog_portfolio.core.id }
output "ec2_product_id" { value = aws_servicecatalog_product.ec2.id }
output "s3_product_id" { value = aws_servicecatalog_product.s3.id }
output "artifacts_bucket" { value = aws_s3_bucket.artifacts.bucket }