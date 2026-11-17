Ransack.configure do |config|
  # 'less than the day after the selected date', so the entire end date is included
  config.add_predicate "lt_next_day",
    arel_predicate: "lt",
    formatter: proc { |v| v.to_date.tomorrow.beginning_of_day },
    compounds: false
end
