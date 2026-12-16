# Unit tests with mocked providers: no Docker daemon needed.
mock_provider "docker" {}
mock_provider "tls" {}
mock_provider "local" {}

run "creates_one_container_per_server_with_its_own_port" {
  command = plan

  variables {
    server_count = 3
  }

  assert {
    condition     = length(docker_container.server) == 3
    error_message = "Expected three servers"
  }

  assert {
    condition     = [for c in docker_container.server : one(c.ports).external] == [2221, 2222, 2223]
    error_message = "SSH ports should be 2221, 2222, 2223"
  }

  assert {
    condition     = strcontains(local_file.inventory.content, "lab-server-3 ansible_host=127.0.0.1 ansible_port=2223")
    error_message = "The inventory must list every server with its port"
  }
}

run "rejects_too_many_servers" {
  command = plan

  variables {
    server_count = 9
  }

  expect_failures = [var.server_count]
}
