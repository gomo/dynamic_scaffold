# frozen_string_literal: true

module DynamicScaffold
  module Form
    # A presentation-only container; its items keep the original form scope.
    class Group
      attr_reader :legend, :items

      def initialize(legend, &item_builder)
        @legend = legend
        @item_builder = item_builder
        @items = []
      end

      def item(type, *args, &block)
        item = @item_builder.call(type, *args, &block)
        @items << item
        item
      end
    end
  end
end
