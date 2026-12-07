FactoryBot.define do
  factory :notification do
    association :application
    recipient { application.user }
    action { "approved" }

    trait :rejected do
      action { "rejected" }
    end

    trait :read do
      read_at { Time.current }
    end
  end
end
