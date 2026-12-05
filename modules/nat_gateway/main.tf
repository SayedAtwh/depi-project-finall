# One Elastic IP + one NAT Gateway per entry in var.nat_subnet_ids.
# - "single" mode: the root module passes one public subnet  -> 1 NAT Gateway.
# - "per_az" mode: the root module passes one public subnet per private AZ.

resource "aws_eip" "nat" {
  for_each = var.nat_subnet_ids

  domain = "vpc"

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-nat-eip-${each.key}"
  })
}

resource "aws_nat_gateway" "this" {
  for_each = var.nat_subnet_ids

  allocation_id     = aws_eip.nat[each.key].id
  subnet_id         = each.value
  connectivity_type = "public"

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-nat-${each.key}"
  })
}
