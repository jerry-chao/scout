defmodule Scout.Matcher do
  defmodule UserFilter do
    defstruct roles: [],
              locations: [],
              job_types: [],
              experience_levels: [],
              remote_only: false,
              visa_sponsorship: false
  end

  defmodule Job do
    defstruct [
      :title,
      :location,
      :job_type,
      :experience_level,
      remote: false,
      visa_sponsorship: false
    ]
  end

  def match_jobs(filter, jobs), do: Enum.filter(jobs, &match_job?(filter, &1))

  def match_job?(%UserFilter{} = f, %Job{} = j) do
    matches_list?(f.roles, j.title) and
      matches_list?(f.locations, j.location) and
      matches_member?(f.job_types, j.job_type) and
      matches_member?(f.experience_levels, j.experience_level) and
      (not f.remote_only or j.remote) and
      (not f.visa_sponsorship or j.visa_sponsorship)
  end

  defp matches_list?([], _value), do: true

  defp matches_list?(keywords, value) do
    downcased = String.downcase(value)
    Enum.any?(keywords, &String.contains?(downcased, String.downcase(&1)))
  end

  defp matches_member?([], _value), do: true
  defp matches_member?(list, value), do: value in list
end
