resource "aws_vpc_endpoint" "dynamodb" {
  vpc_id            = aws_vpc.autoflow_vpc.id
  service_name      = "com.amazonaws.${var.region_default}.dynamodb"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.route_table_private.id]

  tags = {
    Name = "${var.project_name}-dynamodb-vpce"
  }
}
