# AWS Provider Configuration
provider "aws" {
    region = "us-east-2"
    access_key = var.access_key
    secret_key = var.secret_key
}
# Resource: AWS VPC Creation
resource "aws_vpc" "my_vpc" {
    cidr_block = "10.0.0.0/16"
    tags = {
        Name = "my-vpc"
    }
}
# Resource: AWS subnet Creation
resource "aws_subnet" "my_subnet1" {
    vpc_id = aws_vpc.my_vpc.id
    cidr_block = "10.0.1.0/24"
    availability_zone = "us-east-2a"
    map_public_ip_on_launch = true
    tags = {
        Name = "my-subnet"
    }
}
# Resource: AWS subnet creation
resource "aws_subnet" "my_subnet2" {
    vpc_id = aws_vpc.my_vpc.id
    cidr_block = "10.0.2.0/24"
    availability_zone = "us-east-2b"
    map_public_ip_on_launch = true
    tags = {
        Name = "my-subnet-2"
    }
}
# Resource: AWS internet gateway creation
resource "aws_internet_gateway" "my_igw" {
  vpc_id = aws_vpc.my_vpc.id
  tags = {
    Name = "my-internet-gateway"
  }
}
# Resource: AWS route table creation
resource "aws_route_table" "MYRT1" {
  vpc_id = aws_vpc.my_vpc.id
  tags = {
    Name = "my-route-table"
  }
}
# Resource: AWS route table association
resource "aws_route_table_association" "my_rta1" {
  subnet_id = aws_subnet.my_subnet1.id
  route_table_id = aws_route_table.MYRT1.id
}
resource "aws_route_table_association" "my_rta2" {
  subnet_id = aws_subnet.my_subnet2.id
  route_table_id = aws_route_table.MYRT1.id
}
# Resource: aws iam role for creating eks cluster
resource "aws_iam_role" "myrole" {
    name = "myrole"
    assume_role_policy = jsonencode({
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Principal": {
                "Service": [
                    "eks.amazonaws.com"
                ]
            },
            "Action": "sts:AssumeRole"
        }
    ]
})
}
# Resource: AWS IAM role policy attachment
resource "aws_iam_role_policy_attachment" "myrole_policy_attachment" {
  role       = aws_iam_role.myrole.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSServicePolicy"
}

# Resource: AWS EKS Cluster Creation
resource "aws_eks_cluster" "my_eks_cluster" {
  name = "my-eks-cluster"
  role_arn = aws_iam_role.myrole.arn
  version = "1.29" #requrired for auto mode 
  vpc_config {
    subnet_ids = [aws_subnet.my_subnet1.id, aws_subnet.my_subnet2.id]
  }
}
# Resource: AWS IAM role for EKS nodes
resource "aws_iam_role" "eks_node_role" {
    name = "eks-node-role"
    assume_role_policy = jsonencode({
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "sts:AssumeRole"
            ],
            "Principal": {
                "Service": [
                    "ec2.amazonaws.com"
                ]
            }
        }
    ]
}
)
}

# Resource: aws iam role policy attachment for eks nodes
resource "aws_iam_role_policy_attachment" "node_policy_1" {
    role       = aws_iam_role.eks_node_role.name
    policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}
resource "aws_iam_role_policy_attachment" "node_policy_2" {
  role       = aws_iam_role.eks_node_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}
resource "aws_iam_role_policy_attachment" "node_policy_3" {
  role       = aws_iam_role.eks_node_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}
 # Resource: aws eks node group creation
 resource "aws_eks_node_group" "my_node_group" {
   cluster_name    = aws_eks_cluster.my_eks_cluster.name
   node_group_name = "my-node-group"
   node_role_arn   = aws_iam_role.eks_node_role.arn
   instance_types = ["t3.medium"]
   subnet_ids      = [aws_subnet.my_subnet1.id, aws_subnet.my_subnet2.id]
   scaling_config {
     desired_size = 2
     max_size     = 4
     min_size     = 1
   }
   depends_on = [aws_iam_role_policy_attachment.node_policy_1,
     aws_iam_role_policy_attachment.node_policy_2,
     aws_iam_role_policy_attachment.node_policy_3]
 }


