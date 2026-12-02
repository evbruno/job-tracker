args =
  case System.get_env("DEMO_SEED_PASSWORD") do
    nil -> []
    password -> ["--password", password]
  end

Mix.Task.run("demo.seed", args)
