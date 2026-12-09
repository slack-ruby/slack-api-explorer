module Api
  module Helpers
    module ErrorHelpers
      extend ActiveSupport::Concern

      included do
        rescue_from :all, backtrace: true do |e|
          backtrace = e.backtrace[0..5].join("\n  ")
          Api::Middleware.logger.error "#{e.class.name}: #{e.message}\n  #{backtrace}"
          error = { type: 'other_error', message: e.message }
          error[:backtrace] = backtrace
          error!(error, 400)
        end
        # scanners and bad clients sending unsupported methods are not application errors
        rescue_from Grape::Exceptions::MethodNotAllowed do |e|
          Api::Middleware.logger.info "#{e.class.name}: #{e.message}"
          error!({ type: 'method_not_allowed', message: 'Method not allowed.' }, 405, e.headers)
        end
        rescue_from Mongoid::Errors::Validations do |e|
          backtrace = e.backtrace[0..5].join("\n  ")
          Api::Middleware.logger.warn "#{e.class.name}: #{e.message}\n  #{backtrace}"
          error!({
                   type: 'param_error',
                   message: e.document.errors.full_messages.uniq.join(', ') + '.',
                   detail: e.document.errors.messages.each_with_object({}) do |(k, v), h|
                     h[k] = v.uniq
                   end
                 }, 400)
        end
        rescue_from Grape::Exceptions::Validation do |e|
          backtrace = e.backtrace[0..5].join("\n  ")
          Api::Middleware.logger.warn "#{e.class.name}: #{e.message}\n  #{backtrace}"
          error!({
                   type: 'param_error',
                   message: 'Invalid parameters.',
                   detail: { e.params.join(', ') => [e.message] }
                 }, 400)
        end
        rescue_from Grape::Exceptions::ValidationErrors do |e|
          backtrace = e.backtrace[0..5].join("\n  ")
          Api::Middleware.logger.warn "#{e.class.name}: #{e.message}\n  #{backtrace}"
          error!({
                   type: 'param_error',
                   message: 'Invalid parameters.',
                   detail: e.errors.each_with_object({}) do |(k, v), h|
                     # JSON does not permit having a key of type Array
                     h[k.count == 1 ? k.first : k.join(', ')] = v
                   end
                 }, 400)
        end
      end
    end
  end
end
