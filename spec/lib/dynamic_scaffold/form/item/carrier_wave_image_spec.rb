# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DynamicScaffold::Form::Item::CarrierWaveImage do
  describe '#preview_image_style' do
    [
      ['width only', { preview_max_size: { width: '680px' } }, ' max-width: 680px;'],
      ['height only', { preview_max_size: { height: '300px' } }, ' max-height: 300px;'],
      ['width and height', { preview_max_size: { width: '680px', height: '300px' } },
       ' max-width: 680px;max-height: 300px;'],
      ['unspecified', {}, '']
    ].each do |description, options, expected_style|
      it "returns the preview style with #{description}" do
        config = DynamicScaffold::Config.new(Shop, nil)
        item = described_class.new(config, :carrierwave_image, :image, options.dup)

        expect(item.preview_image_style).to eq(expected_style)
        expect(item.preview_image_style).to eq(expected_style)
      end
    end
  end
end
