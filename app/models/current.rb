class Current < ActiveSupport::CurrentAttributes
  attribute :user, :user_agent, :ip_address
end
