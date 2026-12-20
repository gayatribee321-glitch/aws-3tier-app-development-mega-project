# DB subnet group needs subnets in 2 AZs (Private subnet 3 and 4)
resource "aws_db_subnet_group" "main" {
  name       = "${var.project_name}-db-subnet-group"
  subnet_ids = aws_subnet.db[*].id

  tags = { Name = "${var.project_name}-db-subnet-group" }
}

resource "aws_db_instance" "main" {
  identifier        = "${var.project_name}-mysql"
  engine            = "mysql"
  engine_version    = "8.0"
  instance_class    = var.db_instance_class
  allocated_storage = 20
  storage_type      = "gp3"

  db_name  = var.db_name
  username = var.db_username

  # AWS creates and stores the password in Secrets Manager.
  # So NO password is written in code or GitHub.
  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.database.id]
  publicly_accessible    = false
  multi_az               = false # set true for production (more cost)

  backup_retention_period = 1
  skip_final_snapshot     = true # for learning project only
  deletion_protection     = false

  tags = { Name = "${var.project_name}-mysql" }
}
