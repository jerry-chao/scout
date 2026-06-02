alias Scout.Repo
alias Scout.Jobs.{Company, Job}

now = DateTime.utc_now() |> DateTime.truncate(:second)

companies =
  [
    {"Google", "https://careers.google.com", "custom"},
    {"Meta", "https://metacareers.com", "custom"},
    {"Apple", "https://jobs.apple.com", "custom"},
    {"Amazon", "https://amazon.jobs", "custom"},
    {"Microsoft", "https://careers.microsoft.com", "custom"},
    {"Netflix", "https://jobs.netflix.com", "custom"},
    {"Stripe", "https://stripe.com/jobs", "greenhouse"},
    {"OpenAI", "https://openai.com/careers", "custom"},
    {"NVIDIA", "https://nvidia.com/careers", "custom"},
    {"Cloudflare", "https://cloudflare.com/careers", "greenhouse"},
    {"Ramp", "https://ramp.com/careers", "greenhouse"},
    {"Figma", "https://figma.com/careers", "greenhouse"},
    {"Vercel", "https://vercel.com/careers", "custom"},
    {"Databricks", "https://databricks.com/careers", "custom"},
    {"Coinbase", "https://coinbase.com/careers", "custom"},
    {"Airbnb", "https://careers.airbnb.com", "custom"},
    {"Uber", "https://uber.com/careers", "custom"},
    {"Lyft", "https://lyft.com/careers", "custom"},
    {"Shopify", "https://shopify.com/careers", "custom"},
    {"Salesforce", "https://salesforce.com/careers", "custom"},
    {"甘李药业", "https://glxiaozhao.zhiye.com/campus/jobs", "beisen"}
  ]
  |> Enum.map(fn {name, url, ats} ->
    Repo.insert!(%Company{name: name, careers_url: url, ats_type: ats}, on_conflict: :nothing)
  end)
  |> Enum.into(%{}, fn c -> {c.name, c} end)

jobs = [
  {"Google", "Software Engineer, Cloud Platform", "San Francisco", "full_time", "mid", true,
   true},
  {"Google", "Research Scientist, DeepMind", "London", "full_time", "senior", false, true},
  {"Meta", "Backend Engineer, Integrity", "New York", "full_time", "mid", false, true},
  {"Meta", "ML Engineer, Safety", "Remote", "full_time", "senior", true, false},
  {"Apple", "iOS Engineer, Health", "San Francisco", "full_time", "mid", false, true},
  {"Apple", "Hardware Engineer, Silicon", "Austin", "full_time", "senior", false, false},
  {"Amazon", "Software Engineer, AWS", "Seattle", "full_time", "entry", false, true},
  {"Amazon", "Data Scientist, Alexa", "Seattle", "full_time", "mid", false, true},
  {"Microsoft", "Frontend Engineer, Teams", "Remote", "full_time", "mid", true, true},
  {"Microsoft", "DevOps Engineer, Azure", "Seattle", "full_time", "senior", false, true},
  {"Netflix", "Senior Backend Engineer, Streaming", "Remote", "full_time", "senior", true, false},
  {"Netflix", "Data Engineer, Content", "San Francisco", "full_time", "mid", false, false},
  {"Stripe", "Backend Engineer, Payments", "San Francisco", "full_time", "mid", false, true},
  {"Stripe", "Product Manager, Connect", "Remote", "full_time", "senior", true, false},
  {"OpenAI", "Research Scientist, Alignment", "San Francisco", "full_time", "senior", false,
   true},
  {"OpenAI", "ML Engineer, GPT", "Remote", "full_time", "mid", true, true},
  {"NVIDIA", "CUDA Engineer, GPU Computing", "Austin", "full_time", "senior", false, true},
  {"Cloudflare", "Systems Engineer, Edge", "Austin", "full_time", "mid", false, true},
  {"Cloudflare", "Security Engineer", "Remote", "full_time", "senior", true, false},
  {"Ramp", "Full Stack Engineer, Dashboard", "New York", "full_time", "mid", false, true},
  {"Figma", "Frontend Engineer, Editor", "San Francisco", "full_time", "mid", false, false},
  {"Vercel", "Software Engineer, Infra", "Remote", "full_time", "mid", true, false},
  {"Databricks", "Backend Engineer, Spark", "San Francisco", "full_time", "senior", false, true},
  {"Coinbase", "Blockchain Engineer", "Remote", "full_time", "mid", true, false},
  {"Airbnb", "Product Manager, Search", "San Francisco", "full_time", "senior", false, true},
  {"Uber", "ML Engineer, Pricing", "New York", "full_time", "mid", false, true},
  {"Lyft", "Mobile Engineer, Rider", "San Francisco", "full_time", "entry", false, false},
  {"Shopify", "Full Stack Engineer, Storefront", "Remote", "full_time", "mid", true, false},
  {"Salesforce", "Platform Engineer, Heroku", "San Francisco", "full_time", "senior", false,
   true},
  {"Salesforce", "QA Engineer, Commerce Cloud", "Remote", "contract", "mid", true, false}
]

jobs
|> Enum.with_index()
|> Enum.each(fn {{name, title, loc, type, level, remote, visa}, i} ->
  c = companies[name]

  Repo.insert!(%Job{
    title: title,
    company_id: c.id,
    url: "#{c.careers_url}/#{i + 1}",
    location: loc,
    job_type: type,
    experience_level: level,
    remote: remote,
    visa_sponsorship: visa,
    external_id: "seed-#{i + 1}",
    discovered_at: DateTime.add(now, -rem(i * 47, 1440), :minute)
  })
end)

IO.puts("Seeded #{length(Map.keys(companies))} companies and #{length(jobs)} jobs.")
